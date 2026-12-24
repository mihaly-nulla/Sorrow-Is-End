using Unity.Mathematics;
using UnityEngine;
using System.Collections.Generic;
using Unity.Collections;
using Unity.Jobs;
using Unity.Burst;

namespace SpaceGraphicsToolkit.Landscape
{
	/// <summary>This component renders landscape details using GPU instancing and handles high-detail prefab swapping with dithered crossfading.</summary>
	[AddComponentMenu("Space Graphics Toolkit/SGT Landscape Static Spawner")]
	public class SgtLandscapeStaticSpawner : SgtLandscapeSpawner
	{
		private const int BATCH_SIZE = 1000;

		private struct SuperTileKey : System.IEquatable<SuperTileKey>
		{
			public long u, v;
			public int  faceIndex;

			public bool Equals(SuperTileKey other) => u == other.u && v == other.v && faceIndex == other.faceIndex;
			public override int GetHashCode() => unchecked((int)((17 * 23 + u) * 23 + v) * 23 + faceIndex);
		}

		private class Batch
		{
			public MaterialPropertyBlock Properties = new MaterialPropertyBlock();
			public Texture2D             DataTex;
			public int                   Count;
			public Bounds                Bounds;

			public void EnsureTexture()
			{
				if (DataTex == null)
				{
					DataTex            = new Texture2D(BATCH_SIZE, 3, TextureFormat.RGBAFloat, false, true);
					DataTex.hideFlags  = HideFlags.DontSave;
					DataTex.filterMode = FilterMode.Point;
					DataTex.wrapMode   = TextureWrapMode.Clamp;
				}
			}

			public void Dispose()
			{
				if (DataTex != null)
				{
					if (Application.isPlaying) Destroy(DataTex);
					else DestroyImmediate(DataTex);
					DataTex = null;
				}
			}
		}

		private class PooledPrefab
		{
			public GameObject GameObject;
			public Renderer[] Renderers;
		}

		private class SuperTileData
		{
			public SuperTileKey            Key;
			public double3                 BakedOffset;
			public List<TileData>          ActiveTiles = new List<TileData>();
			public List<Batch>             Batches     = new List<Batch>();
			public Bounds                  Bounds;

			public NativeArray<double3>    JobPositions;
			public NativeArray<quaternion> JobRotations;
			public NativeArray<float>      JobScales;
			public NativeArray<float>      JobSeeds;
			public NativeArray<float>      JobColors;
			public NativeArray<int>        JobIDs;
			public NativeArray<byte>       JobIsSpawned;
			public NativeQueue<int>        JobChangedIndices;

			public NativeArray<float4>     JobDataA;
			public NativeArray<float4>     JobDataB;
			public NativeArray<float4>     JobDataC;

			public JobHandle               JobHandle;
			public bool                    JobRunning;
			public bool                    PositionsDirty;
			public bool                    StaticDirty;

			public int                     CurrentCapacity;
			public int                     CurrentTotalCount;

			public Batch AddBatch(Stack<Batch> batchPool)
			{
				var batch = batchPool.Count > 0 ? batchPool.Pop() : new Batch();
				Batches.Add(batch);
				return batch;
			}

			public void ClearBatches(Stack<Batch> batchPool)
			{
				foreach (var batch in Batches)
				{
					batch.Count = 0;
					batchPool.Push(batch);
				}
				Batches.Clear();
			}

			public void AllocateArrays()
			{
				JobPositions      = new NativeArray<double3>(CurrentCapacity, Allocator.Persistent);
				JobRotations      = new NativeArray<quaternion>(CurrentCapacity, Allocator.Persistent);
				JobScales         = new NativeArray<float>(CurrentCapacity, Allocator.Persistent);
				JobSeeds          = new NativeArray<float>(CurrentCapacity, Allocator.Persistent);
				JobColors         = new NativeArray<float>(CurrentCapacity, Allocator.Persistent);
				JobIDs            = new NativeArray<int>(CurrentCapacity, Allocator.Persistent);
				JobIsSpawned      = new NativeArray<byte>(CurrentCapacity, Allocator.Persistent);
				JobChangedIndices = new NativeQueue<int>(Allocator.Persistent);

				JobDataA          = new NativeArray<float4>(CurrentCapacity, Allocator.Persistent);
				JobDataB          = new NativeArray<float4>(CurrentCapacity, Allocator.Persistent);
				JobDataC          = new NativeArray<float4>(CurrentCapacity, Allocator.Persistent);
			}

			public void DisposeArrays()
			{
				if (JobPositions.IsCreated)      JobPositions.Dispose();
				if (JobRotations.IsCreated)      JobRotations.Dispose();
				if (JobScales.IsCreated)         JobScales.Dispose();
				if (JobSeeds.IsCreated)          JobSeeds.Dispose();
				if (JobColors.IsCreated)         JobColors.Dispose();
				if (JobIDs.IsCreated)            JobIDs.Dispose();
				if (JobIsSpawned.IsCreated)      JobIsSpawned.Dispose();
				if (JobChangedIndices.IsCreated) JobChangedIndices.Dispose();

				if (JobDataA.IsCreated)          JobDataA.Dispose();
				if (JobDataB.IsCreated)          JobDataB.Dispose();
				if (JobDataC.IsCreated)          JobDataC.Dispose();

				CurrentCapacity   = 0;
				CurrentTotalCount = 0;
			}

			public void Reset(Stack<Batch> batchPool)
			{
				Key            = default(SuperTileKey);
				JobRunning     = false;
				PositionsDirty = false;
				StaticDirty    = false;
				Bounds         = default(Bounds);

				ActiveTiles.Clear();
				ClearBatches(batchPool);

				CurrentTotalCount = 0;
			}
		}

		private class TileData
		{
			public Tile                    Tile;
			public SuperTileData           SuperTile;
			public Bounds                  TileBounds;
			public int                     GlobalStartIndex;
			public float                   Opacity;
			public bool                    Despawning;
			public bool                    IsFading;
			public int                     Count;
			public long                    SortKey;
			public NativeArray<double3>    Positions;
			public NativeArray<quaternion> Rotations;
			public NativeArray<float>      Scales;
			public NativeArray<float>      Seeds;
			public NativeArray<float>      Colors;
			public NativeArray<int>        TileIDs;
			public NativeArray<byte>       IsSpawned;
			public PooledPrefab[]          SpawnedInstances;
			public List<int>               ActiveSpawnIndices = new List<int>();

			public void Allocate(int count)
			{
				Count = count;

				if (!Positions.IsCreated || Positions.Length < count)
				{
					DisposeNative();

					Positions = new NativeArray<double3>(count, Allocator.Persistent);
					Rotations = new NativeArray<quaternion>(count, Allocator.Persistent);
					Scales    = new NativeArray<float>(count, Allocator.Persistent);
					Seeds     = new NativeArray<float>(count, Allocator.Persistent);
					Colors    = new NativeArray<float>(count, Allocator.Persistent);
					TileIDs   = new NativeArray<int>(count, Allocator.Persistent);
					IsSpawned = new NativeArray<byte>(count, Allocator.Persistent);
				}
				else
				{
					for (var i = 0; i < count; i++)
					{
						IsSpawned[i] = 0;
					}
				}

				if (SpawnedInstances == null || SpawnedInstances.Length != count)
				{
					SpawnedInstances = new PooledPrefab[count];
				}
				else
				{
					System.Array.Clear(SpawnedInstances, 0, count);
				}

				ActiveSpawnIndices.Clear();
			}

			public void ComputeSortKey()
			{
				var c = (int3)math.round((float3)TileBounds.center / 200.0f);
				SortKey = ((long)(c.x + 16384) << 30) | ((long)(c.y + 16384) << 15) | (long)(c.z + 16384);
			}

			public void ClearSpawns(Stack<PooledPrefab> pool)
			{
				if (SpawnedInstances != null)
				{
					for (var i = 0; i < ActiveSpawnIndices.Count; i++)
					{
						int idx = ActiveSpawnIndices[i];
						var instance = SpawnedInstances[idx];

						if (instance != null)
						{
							if (instance.GameObject != null)
							{
								instance.GameObject.SetActive(false);
								pool.Push(instance);
							}
							SpawnedInstances[idx] = null;
						}

						if (IsSpawned.IsCreated)
						{
							IsSpawned[idx] = 0;
						}
					}
					ActiveSpawnIndices.Clear();
				}
			}

			public void DisposeNative()
			{
				if (Positions.IsCreated) Positions.Dispose();
				if (Rotations.IsCreated) Rotations.Dispose();
				if (Scales.IsCreated)    Scales.Dispose();
				if (Seeds.IsCreated)     Seeds.Dispose();
				if (Colors.IsCreated)    Colors.Dispose();
				if (TileIDs.IsCreated)   TileIDs.Dispose();
				if (IsSpawned.IsCreated) IsSpawned.Dispose();
			}

			public void Dispose()
			{
				DisposeNative();
			}

			public void Reset()
			{
				Tile             = default(Tile);
				SuperTile        = null;
				TileBounds       = default;
				GlobalStartIndex = 0;
				Opacity          = 0.0f;
				Despawning       = false;
				IsFading         = false;
				Count            = 0;
				SortKey          = 0;
				SpawnedInstances = null;
				ActiveSpawnIndices.Clear();
			}
		}

		[BurstCompile]
		private struct EvaluateStateJob : IJobParallelFor
		{
			[ReadOnly]  public NativeArray<double3>  Positions;
			[ReadOnly]  public NativeArray<byte>     IsSpawned;
			public double3                           ObserverLocalPosition;
			public double                            SpawnRangeSq;
			public double                            DespawnRangeSq;
			public bool                              HasSwapPrefab;

			[WriteOnly] public NativeQueue<int>.ParallelWriter ChangedIndices;

			public void Execute(int index)
			{
				var distSq     = math.distancesq(Positions[index], ObserverLocalPosition);
				var isSpawned  = IsSpawned[index] != 0;
				var shouldHave = HasSwapPrefab && (isSpawned ? distSq < DespawnRangeSq : distSq < SpawnRangeSq);

				if (shouldHave != isSpawned)
				{
					ChangedIndices.Enqueue(index);
				}
			}
		}

		[BurstCompile]
		private struct BuildMatricesJob : IJobParallelFor
		{
			[ReadOnly] public double3                 SpawnOffset;
			[ReadOnly] public NativeArray<double3>    Positions;
			[ReadOnly] public NativeArray<quaternion> Rotations;
			[ReadOnly] public NativeArray<float>      Scales;
			[ReadOnly] public NativeArray<float>      Seeds;
			[ReadOnly] public NativeArray<float>      Colors;
			[ReadOnly] public NativeArray<int>        TileIDs;
			[ReadOnly] public NativeArray<byte>       IsSpawned;

			[WriteOnly] public NativeArray<float4> DataA;
			[WriteOnly] public NativeArray<float4> DataB;
			[WriteOnly] public NativeArray<float4> DataC;

			public void Execute(int i)
			{
				var t = (float3)(Positions[i] - SpawnOffset);

				var packedW = IsSpawned[i] == 1 ? -1.0f : 1.0f;

				DataA[i] = new float4(t, Scales[i]);
				DataB[i] = new float4(Rotations[i].value);
				DataC[i] = new float4(Seeds[i], TileIDs[i], Colors[i], packedW);
			}
		}

		/// <summary>The mesh that will be rendered.</summary>
		public Mesh StaticMesh { set { staticMesh = value; } get { return staticMesh; } } [SerializeField] private Mesh staticMesh;

		/// <summary>The material that will be rendered.
		/// NOTE: This must use the <b>SGT / Landscape Static</b> material.</summary>
		public Material StaticMaterial { set { staticMaterial = value; } get { return staticMaterial; } } [SerializeField] private Material staticMaterial;

		/// <summary>The prefab to spawn when in range.</summary>
		public GameObject SwapPrefab { set { swapPrefab = value; } get { return swapPrefab; } } [SerializeField] private GameObject swapPrefab;

		/// <summary>The range in meters to replace the instance with a prefab.</summary>
		public float SwapRange { set { swapRange = value; } get { return swapRange; } } [SerializeField] private float swapRange = 10.0f;

		/// <summary>The distance over which the crossfade occurs.</summary>
		public float SwapFalloff { set { swapFalloff = value; } get { return swapFalloff; } } [SerializeField] private float swapFalloff = 2.0f;

		/// <summary>The speed at which tiles fade in and out when spawning/despawning.</summary>
		public float FadeSpeed { set { fadeSpeed = value; } get { return fadeSpeed; } } [SerializeField] private float fadeSpeed = 2.0f;

		[System.NonSerialized] private Dictionary<SuperTileKey, SuperTileData> superTiles       = new Dictionary<SuperTileKey, SuperTileData>();
		[System.NonSerialized] private List<SuperTileData>                     activeSuperTiles = new List<SuperTileData>();
		[System.NonSerialized] private Dictionary<Tile, TileData>              tileDataMap      = new Dictionary<Tile, TileData>();
		[System.NonSerialized] private Stack<PooledPrefab>                     prefabPool       = new Stack<PooledPrefab>();
		[System.NonSerialized] private Stack<TileData>                         tileDataPool     = new Stack<TileData>();
		[System.NonSerialized] private Stack<SuperTileData>                    superTilePool    = new Stack<SuperTileData>();
		[System.NonSerialized] private Stack<Batch>                            batchPool        = new Stack<Batch>();

		[System.NonSerialized] private Vector4[] tileOpacities = new Vector4[256];
		[System.NonSerialized] private int       fadingTileCount;
		[System.NonSerialized] private bool      opacitiesDirty;

		[System.NonSerialized] private int superTileSize = 1;

		private static readonly int _SGT_TileOpacities = Shader.PropertyToID("_SGT_TileOpacities");
		private static readonly int _SGT_ObjectToWorld = Shader.PropertyToID("_SGT_ObjectToWorld");
		private static readonly int _SGT_ImpostorTex   = Shader.PropertyToID("_SGT_ImpostorTex");
		private static readonly int _SGT_ImpostorDataC = Shader.PropertyToID("_SGT_ImpostorDataC");
		private static readonly int _SGT_SwapData      = Shader.PropertyToID("_SGT_SwapData");
		private static readonly int _SGT_TintA         = Shader.PropertyToID("_SGT_TintA");
		private static readonly int _SGT_TintB         = Shader.PropertyToID("_SGT_TintB");

		private static List<Renderer>        tempRenderers = new List<Renderer>();
		private static MaterialPropertyBlock tempProperties;

		public void MarkStaticDirty()
		{
			foreach (var stData in activeSuperTiles)
			{
				stData.StaticDirty = true;
			}
		}

		private void SetTileFading(TileData data, bool fading)
		{
			if (data.IsFading != fading)
			{
				data.IsFading    = fading;
				fadingTileCount += fading ? 1 : -1;
			}
		}

		private void UpdateFading()
		{
			if (fadingTileCount <= 0 || activeSuperTiles.Count == 0 || fadeSpeed <= 0.0f) return;

			opacitiesDirty = true;
			var delta      = fadeSpeed * Time.deltaTime;

			for (int s = activeSuperTiles.Count - 1; s >= 0; s--)
			{
				var stData = activeSuperTiles[s];

				for (var i = stData.ActiveTiles.Count - 1; i >= 0; i--)
				{
					var data = stData.ActiveTiles[i];

					if (data.Despawning)
					{
						data.Opacity -= delta;

						if (data.Opacity <= 0.0f)
						{
							SetTileFading(data, false);
							CompleteJob(stData);
							tileDataMap.Remove(data.Tile);
							stData.ActiveTiles.RemoveAt(i);
							ReturnTileData(data);
							stData.PositionsDirty = true;
							continue;
						}

						WriteTileOpacity(data.Tile.id, data.Opacity);
					}
					else if (data.Opacity < 1.0f)
					{
						data.Opacity = Mathf.Min(1.0f, data.Opacity + delta);

						if (data.Opacity >= 1.0f)
						{
							SetTileFading(data, false);
						}

						WriteTileOpacity(data.Tile.id, data.Opacity);
					}
				}

				if (stData.ActiveTiles.Count == 0)
				{
					activeSuperTiles.RemoveAt(s);
					superTiles.Remove(stData.Key);
					stData.Reset(batchPool);
					superTilePool.Push(stData);
				}
			}
		}

		private void WriteTileOpacity(int index, float opacity)
		{
			var packedIndex = index >> 2;
			var component   = index & 3;

			var v = tileOpacities[packedIndex];

			v[component] = opacity;

			tileOpacities[packedIndex] = v;
		}

		private void CompleteJob(SuperTileData stData)
		{
			if (stData.JobRunning == true)
			{
				stData.JobHandle.Complete();
				stData.JobRunning = false;
				ProcessJobResults(stData);
			}
		}

		private void ProcessJobResults(SuperTileData stData)
		{
			if (stData.JobChangedIndices.IsCreated == false) return;

			var changedSpawn = false;

			while (stData.JobChangedIndices.TryDequeue(out int globalIndex))
			{
				TileData data = null;

				int lo = 0;
				int hi = stData.ActiveTiles.Count - 1;

				while (lo <= hi)
				{
					int mid = (lo + hi) / 2;
					var td = stData.ActiveTiles[mid];
					int end = td.GlobalStartIndex + td.Count;

					if (globalIndex >= td.GlobalStartIndex && globalIndex < end)
					{
						data = td;
						break;
					}

					if (globalIndex < td.GlobalStartIndex) hi = mid - 1;
					else lo = mid + 1;
				}

				if (data == null) continue;

				int localIndex = globalIndex - data.GlobalStartIndex;
				bool isSpawned = data.IsSpawned[localIndex] != 0;

				if (isSpawned == false)
				{
					if (swapPrefab == null || parent == null) continue;

					PooledPrefab instance;

					if (prefabPool.Count > 0)
					{
						instance = prefabPool.Pop();
						if (instance.GameObject != null) instance.GameObject.SetActive(true);
					}
					else
					{
						var clone = Instantiate(swapPrefab);
						clone.GetComponentsInChildren(true, tempRenderers);
						instance = new PooledPrefab { GameObject = clone, Renderers = tempRenderers.ToArray() };
					}

					if (instance.GameObject != null)
					{
						var pos = data.Positions[localIndex];
						var rot = data.Rotations[localIndex];
						var sca = swapPrefab.transform.localScale * data.Scales[localIndex];

						parent.AddChild(instance.GameObject.transform, pos, rot, sca);

						foreach (var r in instance.Renderers)
						{
							if (r == null) continue;
							r.GetPropertyBlock(tempProperties);
							tempProperties.SetVector(_SGT_ImpostorDataC, new Vector4(data.Seeds[localIndex], data.Tile.id, data.Colors[localIndex], 1.0f));
							tempProperties.SetVector(_SGT_SwapData, new Vector4(swapRange, 1.0f / Mathf.Max(swapFalloff, 0.001f)));
							tempProperties.SetColor(_SGT_TintA, TintA);
							tempProperties.SetColor(_SGT_TintB, TintB);
							r.SetPropertyBlock(tempProperties);
						}
					}

					data.SpawnedInstances[localIndex] = instance;
					data.IsSpawned[localIndex]        = 1;
					stData.JobIsSpawned[globalIndex]  = 1;

					data.ActiveSpawnIndices.Add(localIndex);
					changedSpawn = true;
				}
				else
				{
					var instance = data.SpawnedInstances[localIndex];
					if (instance != null)
					{
						if (instance.GameObject != null)
						{
							instance.GameObject.SetActive(false);
							prefabPool.Push(instance);
						}
						data.SpawnedInstances[localIndex] = null;
					}

					data.IsSpawned[localIndex]       = 0;
					stData.JobIsSpawned[globalIndex] = 0;

					int listIndex = data.ActiveSpawnIndices.IndexOf(localIndex);
					if (listIndex >= 0)
					{
						data.ActiveSpawnIndices[listIndex] = data.ActiveSpawnIndices[data.ActiveSpawnIndices.Count - 1];
						data.ActiveSpawnIndices.RemoveAt(data.ActiveSpawnIndices.Count - 1);
					}

					changedSpawn = true;
				}
			}

			if (changedSpawn) stData.StaticDirty = true;
		}

		private void RebuildJobArrays(SuperTileData stData)
		{
			var totalCount = 0;
			foreach (var data in stData.ActiveTiles) totalCount += data.Count;

			if (totalCount == 0)
			{
				stData.CurrentTotalCount = 0;
				stData.PositionsDirty    = false;
				return;
			}

			if (totalCount > stData.CurrentCapacity)
			{
				stData.DisposeArrays();
				stData.CurrentCapacity = Mathf.Max(1024, Mathf.NextPowerOfTwo(totalCount));
				stData.AllocateArrays();
			}

			stData.CurrentTotalCount = totalCount;

			var index = 0;
			foreach (var data in stData.ActiveTiles)
			{
				data.GlobalStartIndex = index;
				var count = data.Count;

				if (count > 0)
				{
					NativeArray<double3>.Copy(data.Positions, 0, stData.JobPositions, index, count);
					NativeArray<quaternion>.Copy(data.Rotations, 0, stData.JobRotations, index, count);
					NativeArray<float>.Copy(data.Scales, 0, stData.JobScales, index, count);
					NativeArray<float>.Copy(data.Seeds, 0, stData.JobSeeds, index, count);
					NativeArray<float>.Copy(data.Colors, 0, stData.JobColors, index, count);
					NativeArray<int>.Copy(data.TileIDs, 0, stData.JobIDs, index, count);
					NativeArray<byte>.Copy(data.IsSpawned, 0, stData.JobIsSpawned, index, count);
				}

				index += count;
			}

			stData.PositionsDirty = false;
			stData.StaticDirty    = true;
		}

		private void UpdateJobs(SuperTileData stData, double3 localObserverPos, float scale)
		{
			if (stData.JobRunning == true && stData.JobHandle.IsCompleted == true)
			{
				CompleteJob(stData);
			}

			if (stData.JobRunning == false)
			{
				if (stData.PositionsDirty == true) RebuildJobArrays(stData);

				if (stData.CurrentTotalCount > 0)
				{
					var safeScale      = math.max(0.0001, (double)scale);
					var spawnRangeSq   = (swapRange / safeScale) * (swapRange / safeScale);
					var despawnRangeSq = ((swapRange + swapFalloff * 0.1) / safeScale) * ((swapRange + swapFalloff * 0.1) / safeScale);

					stData.JobChangedIndices.Clear();

					stData.JobHandle = new EvaluateStateJob {
						Positions             = stData.JobPositions,
						IsSpawned             = stData.JobIsSpawned,
						ObserverLocalPosition = localObserverPos,
						SpawnRangeSq          = spawnRangeSq,
						DespawnRangeSq        = despawnRangeSq,
						HasSwapPrefab         = swapPrefab != null,
						ChangedIndices        = stData.JobChangedIndices.AsParallelWriter()
					}.Schedule(stData.CurrentTotalCount, 64);

					stData.JobRunning = true;
				}
			}
		}

		private TileData GetTileData()
		{
			return tileDataPool.Count > 0 ? tileDataPool.Pop() : new TileData();
		}

		private void ReturnTileData(TileData data)
		{
			SetTileFading(data, false);
			data.ClearSpawns(prefabPool);
			data.Reset();
			tileDataPool.Push(data);
		}

		/// <summary>Binary search insert into a sorted list by precomputed sort key.</summary>
		private void InsertSorted(SuperTileData stData, TileData data)
		{
			var lo = 0;
			var hi = stData.ActiveTiles.Count;

			while (lo < hi)
			{
				var mid = (lo + hi) >> 1;
				if (stData.ActiveTiles[mid].SortKey <= data.SortKey) lo = mid + 1;
				else hi = mid;
			}

			stData.ActiveTiles.Insert(lo, data);
		}

		protected override void HandleSpawn(Tile tile, NativeList<double3> positions, NativeList<quaternion> rotations, NativeList<float> scales, NativeList<float> seeds, NativeList<float> colors, NativeList<int> tileIDs)
		{
			long su = tile.u / superTileSize;
			long sv = tile.v / superTileSize;
			var stKey = new SuperTileKey { u = su, v = sv, faceIndex = tile.faceIndex };

			if (superTiles.TryGetValue(stKey, out var stData) == false)
			{
				stData     = superTilePool.Count > 0 ? superTilePool.Pop() : new SuperTileData();
				stData.Key = stKey;
				superTiles[stKey] = stData;
				activeSuperTiles.Add(stData);
			}

			CompleteJob(stData);

			if (tileDataMap.TryGetValue(tile, out var existingData) == true)
			{
				existingData.Despawning = false;
				SetTileFading(existingData, existingData.Opacity < 1.0f);
				return;
			}

			var count = tile.spawnCount;
			var data  = GetTileData();

			data.Tile       = tile;
			data.SuperTile  = stData;
			data.Opacity    = fadeSpeed > 0.0f ? 0.0f : 1.0f;
			data.Despawning = false;

			WriteTileOpacity(tile.id, data.Opacity);
			opacitiesDirty = true;
			SetTileFading(data, data.Opacity < 1.0f);

			data.Allocate(count);

			if (count > 0)
			{
				data.TileBounds.SetMinMax((float3)tile.localMin, (float3)tile.localMax);

				var src = tile.spawnIndex;

				NativeArray<double3>   .Copy(positions.AsArray(), src, data.Positions, 0, count);
				NativeArray<quaternion>.Copy(rotations.AsArray(), src, data.Rotations, 0, count);
				NativeArray<float>     .Copy(   scales.AsArray(), src, data.Scales   , 0, count);
				NativeArray<float>     .Copy(    seeds.AsArray(), src, data.Seeds    , 0, count);
				NativeArray<float>     .Copy(   colors.AsArray(), src, data.Colors   , 0, count);
				NativeArray<int>       .Copy(  tileIDs.AsArray(), src, data.TileIDs  , 0, count);
			}

			data.ComputeSortKey();

			tileDataMap[tile] = data;
			InsertSorted(stData, data);

			stData.StaticDirty    = true;
			stData.PositionsDirty = true;
		}

		protected override void HandleDespawn(Tile tile)
		{
			if (tileDataMap.TryGetValue(tile, out var data) == true)
			{
				CompleteJob(data.SuperTile);
				data.Despawning = true;
				SetTileFading(data, true);
			}
		}

		protected override void HandleDispose()
		{
			base.HandleDispose();

			CleanupStaticSpawner();
		}

		private void RebuildBatches(SuperTileData stData)
		{
			if (stData.CurrentTotalCount == 0 || stData.JobDataA.IsCreated == false || parent == null)
			{
				stData.ClearBatches(batchPool);
				stData.StaticDirty = false;
				return;
			}

			stData.BakedOffset = parent.SpawnOffset;

			new BuildMatricesJob {
				SpawnOffset = stData.BakedOffset,
				Positions   = stData.JobPositions,
				Rotations   = stData.JobRotations,
				Scales      = stData.JobScales,
				Seeds       = stData.JobSeeds,
				Colors      = stData.JobColors,
				TileIDs     = stData.JobIDs,
				IsSpawned   = stData.JobIsSpawned,
				DataA       = stData.JobDataA,
				DataB       = stData.JobDataB,
				DataC       = stData.JobDataC
			}.Schedule(stData.CurrentTotalCount, 64).Complete();

			stData.ClearBatches(batchPool);
			stData.Bounds = default(Bounds);
			bool boundsSet = false;

			Batch currentBatch = null;

			foreach (var data in stData.ActiveTiles)
			{
				int instancesLeft = data.Count;

				while (instancesLeft > 0)
				{
					if (currentBatch == null || currentBatch.Count >= BATCH_SIZE)
					{
						currentBatch = stData.AddBatch(batchPool);
						currentBatch.Bounds = data.TileBounds;
					}
					else
					{
						currentBatch.Bounds.Encapsulate(data.TileBounds);
					}

					if (!boundsSet) { stData.Bounds = data.TileBounds; boundsSet = true; }
					else stData.Bounds.Encapsulate(data.TileBounds);

					int space = BATCH_SIZE - currentBatch.Count;
					int toAdd = Mathf.Min(space, instancesLeft);

					currentBatch.Count += toAdd;
					instancesLeft -= toAdd;
				}
			}

			var offset = 0;

			foreach (var batch in stData.Batches)
			{
				if (batch.Count > 0)
				{
					batch.EnsureTexture();

					var raw = batch.DataTex.GetRawTextureData<float4>();

					NativeArray<float4>.Copy(stData.JobDataA, offset, raw, BATCH_SIZE * 0, batch.Count);
					NativeArray<float4>.Copy(stData.JobDataB, offset, raw, BATCH_SIZE * 1, batch.Count);
					NativeArray<float4>.Copy(stData.JobDataC, offset, raw, BATCH_SIZE * 2, batch.Count);

					batch.DataTex.Apply(false, false);

					batch.Properties.SetTexture(_SGT_ImpostorTex, batch.DataTex);
					batch.Properties.SetVectorArray(_SGT_TileOpacities, tileOpacities);
					batch.Properties.SetVector(_SGT_SwapData, new Vector4(swapRange, 1.0f / Mathf.Max(swapFalloff, 0.001f)));
					batch.Properties.SetColor(_SGT_TintA, TintA);
					batch.Properties.SetColor(_SGT_TintB, TintB);

					offset += batch.Count;
				}
			}

			stData.StaticDirty = false;
		}

		private static Bounds TransformBounds(Matrix4x4 mat, Bounds b)
		{
			var center  = mat.MultiplyPoint3x4(b.center);
			var extents = b.extents;
			var axisX   = mat.MultiplyVector(new Vector3(extents.x, 0, 0));
			var axisY   = mat.MultiplyVector(new Vector3(0, extents.y, 0));
			var axisZ   = mat.MultiplyVector(new Vector3(0, 0, extents.z));

			var newExtents = new Vector3(
				Mathf.Abs(axisX.x) + Mathf.Abs(axisY.x) + Mathf.Abs(axisZ.x),
				Mathf.Abs(axisX.y) + Mathf.Abs(axisY.y) + Mathf.Abs(axisZ.y),
				Mathf.Abs(axisX.z) + Mathf.Abs(axisY.z) + Mathf.Abs(axisZ.z)
			);

			return new Bounds { center = center, extents = newExtents };
		}

		protected override void OnEnable()
		{
			base.OnEnable();

			int maxSpawn = GetApproximateMaximumSpawnCountPerTile();
			if (maxSpawn < 1) maxSpawn = 1;

			superTileSize = Mathf.Max(1, Mathf.FloorToInt(Mathf.Sqrt(1024.0f / maxSpawn)));

			if (tempProperties == null) tempProperties = new MaterialPropertyBlock();
		}

		private void ClearPrefabPool()
		{
			foreach (var instance in prefabPool)
			{
				if (instance != null && instance.GameObject != null)
				{
					if (Application.isPlaying) Destroy(instance.GameObject);
					else DestroyImmediate(instance.GameObject);
				}
			}
			prefabPool.Clear();
		}

		private void CleanupStaticSpawner()
		{
			foreach (var stData in activeSuperTiles)
			{
				CompleteJob(stData);
				stData.DisposeArrays();
				foreach (var data in stData.ActiveTiles)
				{
					data.ClearSpawns(prefabPool);
					data.Dispose();
				}

				stData.Reset(batchPool);
				superTilePool.Push(stData);
			}

			tileDataMap.Clear();
			activeSuperTiles.Clear();
			superTiles.Clear();
			fadingTileCount = 0;
			opacitiesDirty  = false;
			ClearPrefabPool();

			while (tileDataPool.Count > 0)
			{
				tileDataPool.Pop().Dispose();
			}

			while (superTilePool.Count > 0)
			{
				superTilePool.Pop().DisposeArrays();
			}

			while (batchPool.Count > 0)
			{
				batchPool.Pop().Dispose();
			}
		}

		protected virtual void LateUpdate()
		{
			UpdateFading();

			var camPos         = Camera.main != null ? Camera.main.transform.position : Vector3.zero;
			var localCamPos    = math.transform(new double4x4(transform.worldToLocalMatrix), new double3(camPos));
			var lossyScaleX    = transform.lossyScale.x;
			var dirtyOpacities = opacitiesDirty;

			foreach (var stData in activeSuperTiles)
			{
				if (stData.PositionsDirty) RebuildJobArrays(stData);

				UpdateJobs(stData, localCamPos, lossyScaleX);

				if (stData.StaticDirty == true) RebuildBatches(stData);
			}

			if (parent == null || staticMesh == null || staticMaterial == null) return;

			var targetTransform = parent.GetSpawnAnchor();
			var l2w             = targetTransform.localToWorldMatrix;
			var currentOffset   = parent.SpawnOffset;

			foreach (var stData in activeSuperTiles)
			{
				var drift    = (Vector3)(float3)(stData.BakedOffset - currentOffset);
				var driftMat = Matrix4x4.Translate(drift);
				var finalMat = l2w * driftMat;

				foreach (var batch in stData.Batches)
				{
					if (batch.Count > 0)
					{
						if (dirtyOpacities)
						{
							batch.Properties.SetVectorArray(_SGT_TileOpacities, tileOpacities);
						}

						batch.Properties.SetMatrix(_SGT_ObjectToWorld, finalMat);

						var boundsCenterShaderSpace = batch.Bounds.center - (Vector3)(float3)stData.BakedOffset;
						var worldBounds = TransformBounds(finalMat, new Bounds(boundsCenterShaderSpace, batch.Bounds.size));

						Graphics.DrawMeshInstancedProcedural(staticMesh, 0, staticMaterial, worldBounds, batch.Count, batch.Properties);
					}
				}
			}

			opacitiesDirty = false;
		}
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Landscape
{
	using UnityEditor;

	[CanEditMultipleObjects]
	[CustomEditor(typeof(SgtLandscapeStaticSpawner))]
	public class SgtLandscapeStaticSpawner_Editor : SgtLandscapeSpawner_Editor
	{
		protected override void OnTintInspector(ref bool markAsDirty)
		{
			Draw("tintA", ref markAsDirty, "The base tint color of spawned objects.");
			Draw("tintB", ref markAsDirty, "The secondary tint color blended with TintA.");
		}

		protected override void OnInspector()
		{
			base.OnInspector();
			SgtLandscapeStaticSpawner tgt; SgtLandscapeStaticSpawner[] tgts; GetTargets(out tgt, out tgts);

			Separator();

			var markStaticDirty = false;

			BeginError(Any(tgts, t => t.StaticMesh == null));
				Draw("staticMesh", "The mesh that will be rendered.");
			EndError();

			BeginError(Any(tgts, t => t.StaticMaterial == null));
				Draw("staticMaterial", "The material that will be rendered.");
			EndError();

			Separator();

			Draw("swapPrefab", "The prefab to spawn when in range.");
			Draw("swapRange", ref markStaticDirty, "The range in meters to replace the instance with a prefab.");
			Draw("swapFalloff", ref markStaticDirty, "The distance over which the crossfade occurs.");
			Draw("fadeSpeed", "The speed at which tiles fade in and out when spawning/despawning.");

			if (Any(tgts, t => t.SwapPrefab != null && t.StaticMesh == null && t.StaticMaterial == null))
			{
				if (Button("Bake Prefab") == true) Each(tgts, t => TryBakePrefab(t), true, true);
			}

			if (markStaticDirty == true) Each(tgts, t => t.MarkStaticDirty());
		}

		private void TryBakePrefab(SgtLandscapeStaticSpawner s)
		{
			if (s.SwapPrefab != null && s.StaticMesh == null && s.StaticMaterial == null)
			{
				var path = AssetDatabase.GetAssetPath(s.SwapPrefab);

				if (string.IsNullOrEmpty(path) == false)
				{
					var impostor = SgtLandscapeCrossImpostorBuilder_Editor.CreateImpostorAsset(s.SwapPrefab, path);

					SgtLandscapeCrossImpostorBuilder_Editor.Bake(impostor);

					s.StaticMesh     = impostor.BakedMesh;
					s.StaticMaterial = impostor.Material;
				}
			}
		}
	}
}
#endif
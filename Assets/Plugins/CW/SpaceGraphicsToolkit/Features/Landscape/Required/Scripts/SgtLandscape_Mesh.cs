using System.Collections.Generic;
using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace SpaceGraphicsToolkit.Landscape
{
	public partial class SgtLandscape
	{
		[BurstCompile]
		private struct GenerateWeightsJob : IJobParallelFor
		{
			[WriteOnly] public NativeArray<float4> Pixels;
			[ReadOnly]  public int                 Height;
			[ReadOnly]  public int                 Width;

			public void Execute(int index)
			{
				var x    = index % Width;
				var y    = index / Width;
				var step = x / Height;
				var lx   = x - step * Height;

				var f = 1.0f;
				var m = 0.5f;
				var c = f / 3.0f;

				var posA = float2.zero;
				var posB = float2.zero;
				var posC = float2.zero;
				var posD = new float2(c, c);

				if (step == 0)
				{
					posA = new float2(0, 0); posB = new float2(m, 0); posC = new float2(0, m);
				}
				else if (step == 1)
				{
					posA = new float2(f, 0); posB = new float2(m, m); posC = new float2(m, 0);
				}
				else
				{
					posA = new float2(0, f); posB = new float2(0, m); posC = new float2(m, m);
				}

				var invH     = 1.0f / (Height - 1.0f);
				var t        = y * invH;
				var s        = lx * invH;
				var leftPos  = math.lerp(posA, posC, t);
				var rightPos = math.lerp(posB, posD, t);
				var p        = (double2)math.lerp(leftPos, rightPos, s);

				var d = math.round(new double3(1.0 - p.x - p.y, p.x, p.y) * 1024.0) / 1024.0;
				var b = (float3)(d / (d.x + d.y + d.z));

				Pixels[index] = new float4(b.x, b.y, b.z, 1.0f);
			}
		}

		[BurstCompile]
		private struct GenerateNoiseJob : IJob
		{
			[WriteOnly] public NativeArray<Color24> Pixels;
			[ReadOnly]  public uint                 Seed;

			public void Execute()
			{
				var rng = new Unity.Mathematics.Random(Seed);

				for (var i = 0; i < Pixels.Length; i++)
				{
					var r = (byte)(rng.NextFloat() * 255.0f);
					var g = (byte)(rng.NextFloat() * 255.0f);
					var b = (byte)(rng.NextFloat() * 255.0f);

					Pixels[i] = new Color24(r, g, b);
				}
			}
		}

		private static readonly int BATCH_CAPACITY    = 35;
		private static readonly int VERTEX_RESOLUTION = 8;

		public static readonly int VERTEX_COUNT   = (VERTEX_RESOLUTION + 1) * (VERTEX_RESOLUTION + 1) * 3;
		public static readonly int INDEX_COUNT    = VERTEX_RESOLUTION * VERTEX_RESOLUTION * 6 * 3;
		public static readonly int TRIANGLE_COUNT = VERTEX_RESOLUTION * VERTEX_RESOLUTION * 2 * 3;

		public  static int       VERTEX_A;
		public  static int       VERTEX_B;
		public  static int       VERTEX_C;
		private static Texture2D PIXEL_WEIGHTS;
		private static Texture2D noiseTex;
		public  static Mesh      visualBlitMesh;

		public static NativeArray<double3> VERTEX_WEIGHTS;
		public static Vector4[]            VERTEX_BARY;
		public static Vector4[]            VERTEX_COORDS;
		public static NativeArray<float3>  VERTEX_POSITIONS;
		public static NativeArray<int>     VERTEX_INDICES;
		public static NativeArray<int>     VERTEX_NEIGHBORS;

		private static List<float3>  tempPositions = new List<float3>();
		private static List<Vector2> tempCoords    = new List<Vector2>();
		private static List<int>     tempIndices   = new List<int>();
		private static List<int>     tempNeighbors = new List<int>();

		[RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.BeforeSceneLoad)]
		private static void PrewarmStaticTextures()
		{
			if (PIXEL_WEIGHTS == null) GenerateTex();
			if (noiseTex == null)      GenerateNoiseTex();
		}

		public void TryGenerateMeshData()
		{
			if (VERTEX_WEIGHTS.IsCreated == true) return;

			GenerateTriangleData();

			visualBlitMesh = new Mesh {
				hideFlags   = HideFlags.DontSaveInBuild | HideFlags.DontSaveInEditor,
				indexFormat = IndexFormat.UInt32
			};
			visualBlitMesh.SetVertices(VERTEX_POSITIONS, 0, VERTEX_COUNT, MeshUpdateFlags.DontRecalculateBounds);
			visualBlitMesh.SetIndices(VERTEX_INDICES, 0, INDEX_COUNT, MeshTopology.Triangles, 0, false, 0);
		}

		public static void TryDisposeMeshData()
		{
			if (VERTEX_WEIGHTS.IsCreated == true)
			{
				DisposeTriangleData();
			}

			if (PIXEL_WEIGHTS != null)
			{
				DestroyImmediate(PIXEL_WEIGHTS);
				PIXEL_WEIGHTS = null;
			}

			if (noiseTex != null)
			{
				DestroyImmediate(noiseTex);
				noiseTex = null;
			}
		}

		public static void GenerateTex()
		{
			if (PIXEL_WEIGHTS != null) DestroyImmediate(PIXEL_WEIGHTS);

			PIXEL_WEIGHTS = new Texture2D(PIXEL_WIDTH, PIXEL_HEIGHT, TextureFormat.RGBAFloat, 0, true) {
				filterMode = FilterMode.Point,
				hideFlags  = HideFlags.DontSave
			};

			var totalPixels = PIXEL_WIDTH * PIXEL_HEIGHT;
			var pixels      = new NativeArray<float4>(totalPixels, Allocator.TempJob, NativeArrayOptions.UninitializedMemory);

			var job = new GenerateWeightsJob {
				Pixels = pixels,
				Height = PIXEL_HEIGHT,
				Width  = PIXEL_WIDTH
			};

			job.Schedule(totalPixels, 256).Complete();

			PIXEL_WEIGHTS.SetPixelData(pixels, 0);
			PIXEL_WEIGHTS.Apply(false, true);

			pixels.Dispose();
		}

		private static void GenerateNoiseTex()
		{
			if (noiseTex != null) DestroyImmediate(noiseTex);

			noiseTex = new Texture2D(64, 64, TextureFormat.RGB24, 0, true) {
				filterMode = FilterMode.Bilinear,
				hideFlags  = HideFlags.DontSave
			};

			var pixels = new NativeArray<Color24>(64 * 64, Allocator.TempJob, NativeArrayOptions.UninitializedMemory);

			var job = new GenerateNoiseJob {
				Pixels = pixels,
				Seed   = 1337
			};

			job.Schedule().Complete();

			noiseTex.SetPixelData(pixels, 0);
			noiseTex.Apply(false, true);

			pixels.Dispose();
		}

		private int Insert(float3 posA, float3 posB, float3 posC, float3 posD, float2 coordA, float2 coordB, float2 coordC, float2 coordD)
		{
			var baseIndex = tempPositions.Count;
			var stride    = VERTEX_RESOLUTION + 1;

			for (var i = 0; i <= VERTEX_RESOLUTION; i++)
			{
				var t          = (float)i / VERTEX_RESOLUTION;
				var leftPos    = math.lerp(posA, posC, t);
				var rightPos   = math.lerp(posB, posD, t);
				var leftCoord  = math.lerp(coordA, coordC, t);
				var rightCoord = math.lerp(coordB, coordD, t);

				for (var j = 0; j <= VERTEX_RESOLUTION; j++)
				{
					var s            = (float)j / VERTEX_RESOLUTION;
					var currentIndex = baseIndex + i * stride + j;

					tempPositions.Add(math.lerp(leftPos, rightPos, s));
					tempCoords.Add(math.lerp(leftCoord, rightCoord, s));

					tempNeighbors.Add(j < VERTEX_RESOLUTION ? currentIndex + 1 : currentIndex - 1);
					tempNeighbors.Add(i < VERTEX_RESOLUTION ? currentIndex + stride : currentIndex - stride);
					tempNeighbors.Add(j < VERTEX_RESOLUTION && i < VERTEX_RESOLUTION ? currentIndex + stride + 1 : currentIndex - stride - 1);
				}
			}

			for (var i = 0; i < VERTEX_RESOLUTION; i++)
			{
				for (var j = 0; j < VERTEX_RESOLUTION; j++)
				{
					var start = baseIndex + i * stride + j;

					tempIndices.Add(start);
					tempIndices.Add(start + stride);
					tempIndices.Add(start + 1);
					tempIndices.Add(start + 1);
					tempIndices.Add(start + stride);
					tempIndices.Add(start + stride + 1);
				}
			}

			return baseIndex;
		}

		private static float3 CalculateBary(double2 a, double2 b, double2 c, double2 p)
		{
			var v0    = b - a;
			var v1    = c - a;
			var v2    = p - a;
			var d00   = math.dot(v0, v0);
			var d01   = math.dot(v0, v1);
			var d11   = math.dot(v1, v1);
			var d20   = math.dot(v2, v0);
			var d21   = math.dot(v2, v1);
			var denom = d00 * d11 - d01 * d01;
			var v     = (d11 * d20 - d01 * d21) / denom;
			var w     = (d00 * d21 - d01 * d20) / denom;
			var d     = math.round(new double3(1.0 - v - w, v, w) * 1024.0) / 1024.0;

			return (float3)(d / (d.x + d.y + d.z));
		}

		private void GenerateTriangleData()
		{
			var m = VERTEX_RESOLUTION;
			var f = VERTEX_RESOLUTION * 2;
			var c = f / 3.0f;

			VERTEX_A         = Insert(new float3(0, 0, 0), new float3(m, 0, 0), new float3(0, m, 0), new float3(c, c, 0), new float2(0, 0), new float2(1, 0), new float2(0, 1), new float2(1, 1));
			VERTEX_B         = Insert(new float3(f, 0, 1), new float3(m, m, 1), new float3(m, 0, 1), new float3(c, c, 1), new float2(0, 0), new float2(1, 0), new float2(0, 1), new float2(1, 1));
			VERTEX_C         = Insert(new float3(0, f, 2), new float3(0, m, 2), new float3(m, m, 2), new float3(c, c, 2), new float2(0, 0), new float2(1, 0), new float2(0, 1), new float2(1, 1));
			VERTEX_WEIGHTS   = new NativeArray<double3>(VERTEX_COUNT, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
			VERTEX_BARY      = new Vector4[VERTEX_COUNT];
			VERTEX_COORDS    = new Vector4[VERTEX_COUNT];
			VERTEX_POSITIONS = new NativeArray<float3>(VERTEX_COUNT, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
			VERTEX_INDICES   = new NativeArray<int>(INDEX_COUNT, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
			VERTEX_NEIGHBORS = new NativeArray<int>(VERTEX_COUNT * 3, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);

			for (var i = 0; i < VERTEX_COUNT; i++)
			{
				var bary = CalculateBary(new double2(0, 0), new double2(f, 0), new double2(0, f), tempPositions[i].xy);

				VERTEX_POSITIONS[i] = new float3(i, tempPositions[i].z, 0.0f);
				VERTEX_WEIGHTS[i]   = bary;
				VERTEX_BARY[i]      = new Vector4(bary.x, bary.y, bary.z, 0.0f);
				VERTEX_COORDS[i]    = tempCoords[i];

				VERTEX_NEIGHBORS[i * 3 + 0] = tempNeighbors[i * 3 + 0];
				VERTEX_NEIGHBORS[i * 3 + 1] = tempNeighbors[i * 3 + 1];
				VERTEX_NEIGHBORS[i * 3 + 2] = tempNeighbors[i * 3 + 2];
			}

			for (var i = 0; i < INDEX_COUNT; i++) VERTEX_INDICES[i] = tempIndices[i];
		}

		public static void DisposeTriangleData()
		{
			VERTEX_WEIGHTS.Dispose();
			VERTEX_POSITIONS.Dispose();
			VERTEX_INDICES.Dispose();
			VERTEX_NEIGHBORS.Dispose();

			tempPositions.Clear();
			tempCoords.Clear();
			tempIndices.Clear();
			tempNeighbors.Clear();

			if (visualBlitMesh != null)
			{
				DestroyImmediate(visualBlitMesh);
				visualBlitMesh = null;
			}
		}
	}
}
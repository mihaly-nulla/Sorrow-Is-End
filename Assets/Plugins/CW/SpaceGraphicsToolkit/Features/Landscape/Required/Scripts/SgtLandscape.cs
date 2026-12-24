using System.Collections.Generic;
using Unity.Collections;
using Unity.Mathematics;
using UnityEngine;
using SpaceGraphicsToolkit.Sky;
using SpaceGraphicsToolkit.Volumetrics;

namespace SpaceGraphicsToolkit.Landscape
{
	/// <summary>This is the base class for all landscape types.</summary>
	[ExecuteInEditMode]
	[DefaultExecutionOrder(1000)]
	public abstract partial class SgtLandscape : MonoBehaviour
	{
		public enum DeformType
		{
			Default,
			Sphere
		}

		public struct TriangleHash : System.IEquatable<TriangleHash>
		{
			private double3x3 data;

			public TriangleHash(double3 a, double3 b, double3 c)
			{
				data.c0 = a;
				data.c1 = b;
				data.c2 = c;

				if (CompareVectors(data.c0, data.c1) > 0) Swap(ref data.c0, ref data.c1);
				if (CompareVectors(data.c0, data.c2) > 0) Swap(ref data.c0, ref data.c2);
				if (CompareVectors(data.c1, data.c2) > 0) Swap(ref data.c1, ref data.c2);
			}

			private static int CompareVectors(double3 a, double3 b)
			{
				if (a.x != b.x) return a.x < b.x ? -1 : 1;
				if (a.y != b.y) return a.y < b.y ? -1 : 1;
				if (a.z != b.z) return a.z < b.z ? -1 : 1;
				return 0;
			}

			private static void Swap(ref double3 a, ref double3 b)
			{
				var temp = a; a = b; b = temp;
			}

			public bool Equals(TriangleHash other)
			{
				return data.Equals(other.data);
			}

			public override bool Equals(object obj)
			{
				return obj is TriangleHash other && Equals(other);
			}

			public override int GetHashCode()
			{
				return data.GetHashCode();
			}
		}

		public struct Triangle
		{
			public double3      PositionA;
			public double3      PositionB;
			public double3      PositionC;
			public int          Depth;
			public bool         Split;
			public bool         Fixer;
			public TriangleHash Hash;

			public Triangle(double3 a, double3 b, double3 c, int depth, bool split, bool fixer)
			{
				PositionA = a;
				PositionB = b;
				PositionC = c;
				Depth     = depth;
				Split     = split;
				Fixer     = fixer;
				Hash      = new TriangleHash(a, b, c);
			}

			public double3 Pivot1 { get { return (PositionA + PositionB) * 0.5; } }
			public double3 Pivot2 { get { return (PositionB + PositionC) * 0.5; } }
			public double3 Pivot3 { get { return (PositionC + PositionA) * 0.5; } }

			public double Size1 { get { return math.distance(PositionA, PositionB); } }
			public double Size2 { get { return math.distance(PositionB, PositionC); } }
			public double Size3 { get { return math.distance(PositionC, PositionA); } }
		}

		/// <summary>This allows you to control the LOD detail while in edit mode.</summary>
		public float EditorDetail { set { editorDetail = value; } get { return editorDetail; } } [SerializeField] [Range(1.0f, 20.0f)] private float editorDetail = 1.0f;

		/// <summary>When entering play mode or running the actual game, the landscape will initialize with this level of detail.</summary>
		public float InitDetail { set { initDetail = value; } get { return initDetail; } } [SerializeField] [Range(0.0f, 20.0f)] private float initDetail;

		/// <summary>The overall detail of the landscape relative to the camera distance. The higher you set this, the more triangles it will have.</summary>
		public float Detail { set { detail = value; } get { return detail; } } [SerializeField] [Range(1.0f, 20.0f)] private float detail = 5.0f;

		/// <summary>This allows you to boost the detail of lower LOD stages, so the landscape detail doesn't go too low.</summary>
		public float BoostMultiplier { set { boostMultiplier = value; } get { return boostMultiplier; } } [SerializeField] [Range(1.0f, 3.0f)] private float boostMultiplier = 1.75f;

		/// <summary>The maximum LOD depth this landscape can have.</summary>
		public float MinimumTriangleSize { set { minimumTriangleSize = value; } get { return minimumTriangleSize; } } [SerializeField] private float minimumTriangleSize = 0.1f;

		/// <summary>The maximum amount of seconds we can budget for LOD.</summary>
		public float LodBudget { set { lodBudget = value; } get { return lodBudget; } } [SerializeField] private float lodBudget = 0.001f;

		/// <summary>The maximum LOD chunks that can be generated between each LOD change.</summary>
		public int LodSteps { set { lodSteps = value; } get { return lodSteps; } } [SerializeField] protected int lodSteps = 30;

		/// <summary>If you spawn objects on a massive planet, their positions can degrade from floating point precision. If you enable this, then they will spawn on a separate GameObject in the scene root.</summary>
		public bool UseSpawnAnchor { set { useSpawnAnchor = value; } get { return useSpawnAnchor; } } [SerializeField] private bool useSpawnAnchor;

		/// <summary>The landscape will be rendered using this Material.</summary>
		public Material Material { set { material = value; } get { return material; } } [SerializeField] private Material material;

		/// <summary>If you want atmospheric effects to apply to this landscape, drag and drop it into here.</summary>
		public SgtSky Sky { set { sky = value; } get { return sky; } } [SerializeField] protected SgtSky sky;

		/// <summary>To support massive planets, the global detail/biome UV sizes must be baked into the mesh. This allows you to set up to 4 different tile sizes.</summary>
		public Vector4 GlobalSizes { set { globalSizes = value; } get { return globalSizes; } } [SerializeField] protected Vector4 globalSizes = new Vector4(1.0f, 100.0f, 10000.0f, 1000000.0f);

		public Vector4 GlobalSizesNormalized { get { return globalSizesNormalized; } } [SerializeField] protected Vector4 globalSizesNormalized;

		public Vector4 GlobalTiling { get { return globalTiling; } } [SerializeField] protected Vector4 globalTiling;

		public Vector4 GlobalTilingNormalized { get { return globalTilingNormalized; } } [SerializeField] protected Vector4 globalTilingNormalized;

		/// <summary>The landscape LOD will be based on these transform positions. None/null = The GameObject with the <b>MainCamera</b> tag will be used.</summary>
		public List<Transform> Observers { get { if (observers == null) observers = new List<Transform>(); return observers; } } [SerializeField] private List<Transform> observers;

		/// <summary>Should the landscape cast Unity built-in shadows?</summary>
		public bool CastShadows { set { castShadows = value; } get { return castShadows; } } [SerializeField] private bool castShadows = true;

		/// <summary>Should the landscape receive Unity's built-in shadows?</summary>
		public bool ReceiveShadows { set { receiveShadows = value; } get { return receiveShadows; } } [SerializeField] private bool receiveShadows = true;

		/// <summary>Scale the render bounds to be within range of the camera?</summary>
		public bool CompressBounds { set { compressBounds = value; } get { return compressBounds; } } [SerializeField] private bool compressBounds;

		private static readonly int PIXEL_WIDTH    = 136 * 3;
		private static readonly int PIXEL_HEIGHT   = 136;
		private static readonly int HOLES_CAPACITY = 64;
		private static readonly int ATLAS_COLUMNS  = 5;
		private static readonly int ATLAS_ROWS     = 7;

		[System.NonSerialized] private   FeatureBuffer        featureBuffer;
		[System.NonSerialized] protected NativeList<Triangle> topology;
		[System.NonSerialized] protected NativeList<double3>  cameraPositions;
		[System.NonSerialized] protected NativeList<Triangle> triangles;

		public int                    ActiveHoleCount      { get { return activeHoleCount; } }      [System.NonSerialized] private int                    activeHoleCount;
		public NativeArray<float4>    ActiveHoleDatasNA    { get { return activeHoleDatasNA; } }    [System.NonSerialized] private NativeArray<float4>    activeHoleDatasNA;
		public NativeArray<double4x4> ActiveHoleMatricesNA { get { return activeHoleMatricesNA; } } [System.NonSerialized] private NativeArray<double4x4> activeHoleMatricesNA;

		[System.NonSerialized] protected NativeList<Triangle> createDiffs;
		[System.NonSerialized] protected NativeList<Triangle> deleteDiffs;
		[System.NonSerialized] protected NativeList<Triangle> statusDiffs;
		[System.NonSerialized] protected Material             blitMaterial;

		public static LinkedList<SgtLandscape> AllLandscapes = new LinkedList<SgtLandscape>();

		private LinkedListNode<SgtLandscape> node;

		[System.NonSerialized] private   List<SgtLandscapeCave>       caves            = new List<SgtLandscapeCave>();
		[System.NonSerialized] private   int                          snowHash;
		[System.NonSerialized] private   bool                         markForRebuild;
		[System.NonSerialized] private   System.Diagnostics.Stopwatch stopwatch        = new System.Diagnostics.Stopwatch();
		[System.NonSerialized] protected PendingUpdate                pendingUpdate    = new PendingUpdate();
		[System.NonSerialized] private   List<PendingTriangle>        pendingTriangles = new List<PendingTriangle>();
		[System.NonSerialized] protected PendingPoints                cameraPoints;
		[System.NonSerialized] private   Transform                    spawnAnchor;
		[System.NonSerialized] protected List<SgtLandscapeFeature>    features         = new List<SgtLandscapeFeature>();
		[System.NonSerialized] private   PendingTriangle              rootPending;

		public double3 SpawnOffset { get { return spawnOffset; } } [System.NonSerialized] private double3 spawnOffset;

		public event System.Action<Visual, PendingTriangle> OnAddVisual;
		public event System.Action<PendingTriangle>         OnScheduleTriangle;
		public event System.Action<Visual>                  OnRemoveVisual;
		public event System.Action<Visual>                  OnShowVisual;
		public event System.Action<Visual>                  OnHideVisual;
		public event System.Action                          OnDispose;
		public event System.Action                          OnSpawnOffsetChanged;

		private struct FeatureData
		{
			public Vector4   A, B, C, D, E, Layer;
			public Matrix4x4 Matrix;
		}

		public bool                  IsUpdating     { get { return pendingUpdate.Running; } }
		public bool                  IsActivated    { get { return triangles.IsCreated; } }
		public NativeArray<Triangle> TrianglesArray { get { return triangles.AsArray(); } }

		[System.NonSerialized] private List<FeatureData> tempGlobalDetails  = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempLocalDetails   = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempGlobalFlattens = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempLocalFlattens  = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempGlobalColors   = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempLocalColors    = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempGlobalTextures = new List<FeatureData>();
		[System.NonSerialized] private List<FeatureData> tempLocalTextures  = new List<FeatureData>();

		[System.NonSerialized] private Vector4 featureRangeDetail;
		[System.NonSerialized] private Vector4 featureRangeFlatten;
		[System.NonSerialized] private Vector4 featureRangeColor;
		[System.NonSerialized] private Vector4 featureRangeTexture;

		protected static readonly int _CwMatrix                = Shader.PropertyToID("_CwMatrix");
		protected static readonly int _CwPositionA             = Shader.PropertyToID("_CwPositionA");
		protected static readonly int _CwPositionB             = Shader.PropertyToID("_CwPositionB");
		protected static readonly int _CwPositionC             = Shader.PropertyToID("_CwPositionC");
		protected static readonly int _CwCoordX                = Shader.PropertyToID("_CwCoordX");
		protected static readonly int _CwCoordY                = Shader.PropertyToID("_CwCoordY");
		protected static readonly int _CwCoordZ                = Shader.PropertyToID("_CwCoordZ");
		protected static readonly int _CwCoordW                = Shader.PropertyToID("_CwCoordW");
		protected static readonly int _CwGlobalTiling          = Shader.PropertyToID("_CwGlobalTiling");
		protected static readonly int _CwDepth                 = Shader.PropertyToID("_CwDepth");
		protected static readonly int _CwRadius                = Shader.PropertyToID("_CwRadius");
		protected static readonly int _CwSquareSize            = Shader.PropertyToID("_CwSquareSize");
		protected static readonly int _CwAlbedo                = Shader.PropertyToID("_CwAlbedo");
		protected static readonly int _CwAlbedoSize            = Shader.PropertyToID("_CwAlbedoSize");
		protected static readonly int _CwTopology              = Shader.PropertyToID("_CwTopology");
		protected static readonly int _CwTopologySize          = Shader.PropertyToID("_CwTopologySize");
		protected static readonly int _CwTopologyData          = Shader.PropertyToID("_CwTopologyData");
		protected static readonly int _CwTopologyRange         = Shader.PropertyToID("_CwTopologyRange");
		protected static readonly int _SGT_OceanFade           = Shader.PropertyToID("_SGT_OceanFade");
		protected static readonly int _SGT_OceanDensity        = Shader.PropertyToID("_SGT_OceanDensity");
		protected static readonly int _SGT_OceanHeight         = Shader.PropertyToID("_SGT_OceanHeight");
		protected static readonly int _SGT_OceanLightDirection = Shader.PropertyToID("_SGT_OceanLightDirection");
		protected static readonly int _SGT_OceanLightColor     = Shader.PropertyToID("_SGT_OceanLightColor");
		protected static readonly int _SGT_OceanColor          = Shader.PropertyToID("_SGT_OceanColor");
		protected static readonly int _SGT_OceanSmoothness     = Shader.PropertyToID("_SGT_OceanSmoothness");
		protected static readonly int _SGT_OceanRadius         = Shader.PropertyToID("_SGT_OceanRadius");
		protected static readonly int _CwHoleCount             = Shader.PropertyToID("_CwHoleCount");
		protected static readonly int _CwNoiseTex              = Shader.PropertyToID("_CwNoiseTex");
		protected static readonly int _CwBufferP               = Shader.PropertyToID("_CwBufferP");
		protected static readonly int _CwBufferSize            = Shader.PropertyToID("_CwBufferSize");
		protected static readonly int _CwWeights               = Shader.PropertyToID("_CwWeights");
		protected static readonly int _SGT_WeightTex           = Shader.PropertyToID("_SGT_WeightTex");
		protected static readonly int _CwCoords                = Shader.PropertyToID("_CwCoords");
		protected static readonly int _CwPixelSize             = Shader.PropertyToID("_CwPixelSize");
		protected static readonly int _CwVertexResolution      = Shader.PropertyToID("_CwVertexResolution");
		protected static readonly int _CwFeatureRangeDetail    = Shader.PropertyToID("_CwFeatureRangeDetail");
		protected static readonly int _CwFeatureRangeFlatten   = Shader.PropertyToID("_CwFeatureRangeFlatten");
		protected static readonly int _CwFeatureRangeColor     = Shader.PropertyToID("_CwFeatureRangeColor");
		protected static readonly int _CwFeatureRangeTexture   = Shader.PropertyToID("_CwFeatureRangeTexture");
		protected static readonly int _CwOrigins               = Shader.PropertyToID("_CwOrigins");
		protected static readonly int _CwPositionsA            = Shader.PropertyToID("_CwPositionsA");
		protected static readonly int _CwPositionsB            = Shader.PropertyToID("_CwPositionsB");
		protected static readonly int _CwPositionsC            = Shader.PropertyToID("_CwPositionsC");
		protected static readonly int _CwOffset                = Shader.PropertyToID("_CwOffset");
		protected static readonly int _CwObjectToWorld         = Shader.PropertyToID("_CwObjectToWorld");
		protected static readonly int _CwWorldToObject         = Shader.PropertyToID("_CwWorldToObject");
		protected static readonly int _SGT_LandscapeSnowMask   = Shader.PropertyToID("_SGT_LandscapeSnowMask");
		protected static readonly int _SGT_LandscapeSnowInvert = Shader.PropertyToID("_SGT_LandscapeSnowInvert");
		protected static readonly int _SGT_LandscapeSnowData   = Shader.PropertyToID("_SGT_LandscapeSnowData");

		protected void PrepareBlitMaterial(string title)
		{
			blitMaterial = CW.Common.CwHelper.CreateTempMaterial(title, "Hidden/" + title);

			if (PIXEL_WEIGHTS == null) GenerateTex();
			if (noiseTex == null)      GenerateNoiseTex();

			blitMaterial.SetTexture(_CwNoiseTex, noiseTex);
			blitMaterial.SetTexture(_SGT_WeightTex, PIXEL_WEIGHTS);
			blitMaterial.SetVectorArray(_CwWeights, VERTEX_BARY);
			blitMaterial.SetVectorArray(_CwCoords, VERTEX_COORDS);
			blitMaterial.SetVector(_CwPixelSize, new Vector2(PIXEL_WIDTH, PIXEL_HEIGHT));
			blitMaterial.SetFloat(_CwVertexResolution, VERTEX_RESOLUTION);

			ApplyBlitFeatureData();
		}

		private void ApplyBlitFeatureData()
		{
			if (blitMaterial == null) return;

			SgtLandscapeTextures.Write(blitMaterial);

			var snowMask    = sky != null && sky.SnowMask != null ? sky.SnowMask : Texture2D.blackTexture;
			var snowInvert  = sky != null && sky.SnowInvert ? 1.0f : 0.0f;
			var snowHeight  = sky != null ? sky.SnowHeight : 500.0f;
			var snowFalloff = sky != null ? sky.SnowFalloff : 100.0f;
			var snowShift   = sky != null ? sky.SnowShift : 0.0f;

			blitMaterial.SetTexture(_SGT_LandscapeSnowMask, snowMask);
			blitMaterial.SetFloat(_SGT_LandscapeSnowInvert, snowInvert);
			blitMaterial.SetVector(_SGT_LandscapeSnowData, new Vector4(snowHeight, 1.0f / Mathf.Max(0.0001f, snowFalloff), snowShift, GetSnowBaseHeight()));
			blitMaterial.SetVector(_CwFeatureRangeDetail, featureRangeDetail);
			blitMaterial.SetVector(_CwFeatureRangeFlatten, featureRangeFlatten);
			blitMaterial.SetVector(_CwFeatureRangeColor, featureRangeColor);
			blitMaterial.SetVector(_CwFeatureRangeTexture, featureRangeTexture);

			featureBuffer.Apply(blitMaterial);
		}

		private int CopyFeatures(List<FeatureData> source, int startIndex, bool isGlobalDetail = false)
		{
			for (var i = 0; i < source.Count; i++)
			{
				featureBuffer.SetFeature(startIndex++, source[i], isGlobalDetail);
			}
			return startIndex;
		}

		/// <summary>This allows you to add a child GameObject to your planet with high precision positions, regardless of the planet size.</summary>
		public void AddChild(Transform root, double3 localPos, quaternion localRot, float3 localScale)
		{
			root.SetParent(GetSpawnAnchor(), false);
			root.localPosition = (Vector3)(float3)(localPos - spawnOffset);
			root.localRotation = localRot;
			root.localScale    = (Vector3)localScale;
		}

		public Transform GetSpawnAnchor()
		{
			if (useSpawnAnchor == false) return transform;

			if (spawnAnchor == null)
			{
				var anchorName = "SpawnAnchor (" + gameObject.name + ")";
				var existing   = GameObject.Find(anchorName);

				if (existing != null)
				{
					spawnAnchor = existing.transform;
				}
				else
				{
					spawnAnchor = new GameObject(anchorName).transform;
					spawnAnchor.gameObject.hideFlags = HideFlags.DontSave;
					spawnOffset = double3.zero;
					spawnAnchor.SetPositionAndRotation(transform.position, transform.rotation);
				}
			}

			UpdateAnchor();

			return spawnAnchor;
		}

		private void DisposeAnchor()
		{
			if (spawnAnchor != null)
			{
				DestroyImmediate(spawnAnchor.gameObject);
				spawnAnchor = null;
			}
		}

		private void UpdateAnchor()
		{
			if (spawnAnchor == null) return;

			var planetMatrix     = new double4x4(transform.localToWorldMatrix);
			spawnAnchor.rotation = transform.rotation;
			spawnAnchor.position = (Vector3)(float3)math.transform(planetMatrix, spawnOffset);

			var camPos = default(Vector3);
			if (TryGetFirstObserverWorldPosition(ref camPos) == false) return;

			var snapInterval   = 100.0;
			var snapIntervalSq = snapInterval * snapInterval * 4.0;
			var camLocal       = math.mul(math.inverse(planetMatrix), new double4(camPos.x, camPos.y, camPos.z, 1.0)).xyz;

			if (math.lengthsq(camLocal - spawnOffset) >= snapIntervalSq)
			{
				var snapped = math.round(math.floor(camLocal / snapInterval)) * snapInterval;
				var offset  = (Vector3)(float3)(spawnOffset - snapped);

				for (var i = 0; i < spawnAnchor.childCount; i++)
				{
					spawnAnchor.GetChild(i).localPosition += offset;
				}

				spawnOffset          = snapped;
				spawnAnchor.position = (Vector3)(float3)math.transform(planetMatrix, spawnOffset);

				OnSpawnOffsetChanged?.Invoke();
			}
		}

		public bool GetTilingLayer(float size, ref int index, ref int tiling)
		{
			if (size > 0.0f)
			{
				for (var i = 0; i < 4; i++)
				{
					if (size <= globalSizesNormalized[i])
					{
						index  = i;
						tiling = (int)math.round(globalSizesNormalized[i] / size);
						return true;
					}
				}
			}

			return false;
		}

		public int GetTriangleDepth(int triangleIndex)
		{
			return triangles[triangleIndex].Depth;
		}

		/// <summary>This will call <b>Rebuild</b> the next time this landscape updates.</summary>
		public void MarkForRebuild()
		{
			markForRebuild = true;
		}

		/// <summary>This method will completely reset the landscape and rebuild it from scratch.</summary>
		[ContextMenu("Rebuild")]
		public void Rebuild()
		{
			if (triangles.IsCreated) Dispose();

			TryGenerateMeshData();
			Prepare();

#if UNITY_EDITOR
			UpdateLod(Application.isPlaying ? initDetail : editorDetail, 1.0f, int.MaxValue);
#else
			UpdateLod(initDetail, 1.0f, int.MaxValue);
#endif
		}

		public abstract int           CalculateLodDepth(float triangleSize);
		public abstract double3       GetLocalPoint(double3 localPoint);
		public abstract PendingPoints SchedulePoints(NativeList<double3> localPoints);
		public abstract double3       GetLocalDirection(double3 localPoint);
		public abstract double3       GetWorldDirection(double3 worldPoint);
		public abstract double3       GetWorldPivot(double3 worldPoint);
		public abstract float         GetApproximateWorldDistance(Vector3 worldPoint);

		public double3 GetWorldPoint(double3 worldPoint)
		{
			var localPoint = transform.InverseTransformPoint((float3)worldPoint);

			if (triangles.IsCreated)
			{
				localPoint = (float3)GetLocalPoint((double3)(float3)localPoint);
			}

			return (float3)transform.TransformPoint(localPoint);
		}

		private static double3 GetNormal(double3 vectorA, double3 vectorB, double length)
		{
			var smallsq = length * 0.1; smallsq *= smallsq;

			if (math.lengthsq(vectorA) < smallsq) return vectorB;
			if (math.lengthsq(vectorB) < smallsq) return vectorA;

			return -math.cross(vectorA, vectorB);
		}

		public double3 GetWorldNormal(double3 worldPoint, double3 worldRight, double3 worldForward)
		{
			var sampledPointL = GetWorldPoint(worldPoint - worldRight);
			var sampledPointR = GetWorldPoint(worldPoint + worldRight);
			var sampledPointB = GetWorldPoint(worldPoint - worldForward);
			var sampledPointF = GetWorldPoint(worldPoint + worldForward);
			var sampledNormal = math.normalize(GetNormal(sampledPointR - sampledPointL, sampledPointF - sampledPointB, math.length(worldRight)));

			return math.dot(sampledNormal, sampledPointL - (float3)transform.position) < 0.0 ? -sampledNormal : sampledNormal;
		}

		public double3 GetLocalNormal(double3 localPoint, double3 localRight, double3 localForward)
		{
			var sampledPointL = GetLocalPoint(localPoint - localRight);
			var sampledPointR = GetLocalPoint(localPoint + localRight);
			var sampledPointB = GetLocalPoint(localPoint - localForward);
			var sampledPointF = GetLocalPoint(localPoint + localForward);
			var sampledNormal = math.normalize(GetNormal(sampledPointR - sampledPointL, sampledPointF - sampledPointB, math.length(localRight)));

			return math.dot(sampledNormal, sampledPointL - (float3)transform.position) < 0.0 ? -sampledNormal : sampledNormal;
		}

		/// <summary>This method returns the nearest <b>SgtLandscape</b> to the specified world point.</summary>
		public static SgtLandscape FindNearest(Vector3 worldPosition)
		{
			var bestDistance  = float.PositiveInfinity;
			var bestLandscape = default(SgtLandscape);

			foreach (var landscape in AllLandscapes)
			{
				var distance = landscape.GetApproximateWorldDistance(worldPosition);

				if (distance < bestDistance)
				{
					bestDistance  = distance;
					bestLandscape = landscape;
				}
			}

			return bestLandscape;
		}

		protected virtual float GetSnowBaseHeight()
		{
			return 0.0f;
		}

		protected virtual void OnEnable()
		{
			if (node == null)
			{
				node = AllLandscapes.AddLast(this);
			}
		}

		protected virtual void OnDisable()
		{
			if (node != null)
			{
				if (node.List == AllLandscapes)
				{
					AllLandscapes.Remove(node);
				}
				node = null;
			}

			DisposeAnchor();

			if (triangles.IsCreated == true) Dispose();

			if (AllLandscapes.Count == 0)
			{
				TryDisposeMeshData();
				SgtLandscapeTextures.DisposeAll();
			}
			else
			{
				SgtLandscapeTextures.RebuildAll();
			}

			SgtLandscapeTextures.RebuildAll();
		}

		public void RegisterTextures()
		{
			foreach (var feature in features)
			{
				if (feature != null && feature.isActiveAndEnabled)
				{
					feature.RegisterTextures();
				}
			}
		}

#if UNITY_EDITOR
		[UnityEditor.InitializeOnLoadMethod]
		private static void RegisterEditorReloadHooks()
		{
			UnityEditor.AssemblyReloadEvents.beforeAssemblyReload -= CleanupStaticResources;
			UnityEditor.AssemblyReloadEvents.beforeAssemblyReload += CleanupStaticResources;
		}
#endif

		[RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.SubsystemRegistration)]
		private static void OnSubsystemRegistration()
		{
			CleanupStaticResources();
		}

		protected virtual void Prepare()
		{
			markForRebuild = false;
			snowHash       = sky != null ? sky.CalculateSnowHash() : 0;

			topology             = new NativeList<Triangle>(Allocator.Persistent);
			cameraPositions      = new NativeList<double3>(Allocator.Persistent);
			triangles            = new NativeList<Triangle>(4096, Allocator.Persistent);
			createDiffs          = new NativeList<Triangle>(4096, Allocator.Persistent);
			deleteDiffs          = new NativeList<Triangle>(4096, Allocator.Persistent);
			statusDiffs          = new NativeList<Triangle>(4096, Allocator.Persistent);
			cameraPoints         = new PendingPoints(1);
			activeHoleDatasNA    = new NativeArray<float4>(HOLES_CAPACITY, Allocator.Persistent);
			activeHoleMatricesNA = new NativeArray<double4x4>(HOLES_CAPACITY, Allocator.Persistent);

			features.Clear();
			GetComponentsInChildren(features);
			features.RemoveAll(f => f.isActiveAndEnabled == false || f.transform.parent != transform);

			foreach (var feature in features) feature.Prepare();

			SgtLandscapeTextures.RebuildAll();
		}

		private void AddDetailData(bool isLocal, Matrix4x4 matrix, int globalIndex, int globalTile, Vector2 localTiling, Vector2 localScale, float strata, Texture2D heightTex, float heightMid, float heightRange, Texture2D mask, float maskSharpness, float maskShift, bool maskInvert, Texture2D maskDetail, Vector2 maskDetailTiling, float maskDetailOffset, float replace)
		{
			var d = new FeatureData {
				B = new Vector4(strata, SgtLandscapeTextures.GetHeightIndex(heightTex), -heightRange * heightMid, heightRange),
				C = new Vector4(SgtLandscapeTextures.GetMaskIndex(mask), maskSharpness, maskShift, maskInvert ? 1 : 0),
				D = new Vector4(SgtLandscapeTextures.GetDetailIndex(maskDetail), maskDetailTiling.x, maskDetailTiling.y, maskDetailOffset),
				E = new Vector4(replace, 0.0f, 0.0f, 0.0f)
			};

			if (isLocal)
			{
				d.A      = new Vector4(localTiling.x, localTiling.y, localScale.x, localScale.y);
				d.Matrix = matrix;
				tempLocalDetails.Add(d);
			}
			else if (globalTile > 0)
			{
				var vector = Vector4.zero; vector[globalIndex] = 1.0f;
				d.A        = new Vector4(heightRange * globalTilingNormalized[globalIndex] * globalTile, globalTile, 0.0f, 0.0f);
				d.Layer    = vector;
				tempGlobalDetails.Add(d);
			}
		}

		private void AddTextureData(bool isLocal, Matrix4x4 matrix, Texture2D albedo, bool useMinH, float minH, float minHFalloff, bool useMaxH, float maxH, float maxHFalloff, bool useMinS, float minS, float minSFalloff, bool useMaxS, float maxS, float maxSFalloff, Texture2D mask, float maskSharpness, bool maskInvert, Texture2D maskDetail, Vector2 maskDetailTiling, float maskDetailOffset, float maskShift, Texture2D normal, float strataWeight)
		{
			var d = new FeatureData {
				A = new Vector4(SgtLandscapeTextures.GetAlbedoIndex(albedo), useMinH ? minH : -1.0f, minHFalloff, useMaxH ? maxH : -1.0f),
				B = new Vector4(maxHFalloff, useMinS ? minS : -1.0f, minSFalloff, useMaxS ? maxS : -1.0f),
				C = new Vector4(maxSFalloff, SgtLandscapeTextures.GetMaskIndex(mask), maskSharpness, maskInvert ? 1 : 0),
				D = new Vector4(SgtLandscapeTextures.GetDetailIndex(maskDetail), maskDetailTiling.x, maskDetailTiling.y, maskDetailOffset),
				E = new Vector4(maskShift, SgtLandscapeTextures.GetNormalIndex(normal), strataWeight, 0.0f)
			};

			if (isLocal) { d.Matrix = matrix; tempLocalTextures.Add(d); } else { tempGlobalTextures.Add(d); }
		}

		private void AddColorData(bool isLocal, Matrix4x4 matrix, float variation, float occlusion, float strata, Texture2D gradient, float blur, float offset, float smoothStr, float emitStr, Texture2D mask, float maskSharpness, float maskShift, bool maskInvert, Texture2D maskDetail, Vector2 maskDetailTiling, float maskDetailOffset, float smoothMid, float smoothPow, float emitMid, float emitPow)
		{
			var d = new FeatureData {
				A = new Vector4(variation, occlusion, strata, SgtLandscapeTextures.GetGradientIndex(gradient)),
				B = new Vector4(blur, offset, smoothStr, emitStr),
				C = new Vector4(SgtLandscapeTextures.GetMaskIndex(mask), maskSharpness, maskShift, maskInvert ? 1 : 0),
				D = new Vector4(SgtLandscapeTextures.GetDetailIndex(maskDetail), maskDetailTiling.x, maskDetailTiling.y, maskDetailOffset),
				E = new Vector4(smoothMid, smoothPow, emitMid, emitPow)
			};

			if (isLocal) { d.Matrix = matrix; tempLocalColors.Add(d); } else { tempGlobalColors.Add(d); }
		}

		public void RefreshFeatureData()
		{
			tempGlobalDetails.Clear();
			tempLocalDetails.Clear();
			tempGlobalFlattens.Clear();
			tempLocalFlattens.Clear();
			tempGlobalColors.Clear();
			tempLocalColors.Clear();
			tempGlobalTextures.Clear();
			tempLocalTextures.Clear();

			foreach (var feature in features)
			{
				if (feature == null) continue;

				if (feature is SgtLandscapeBiome b)
				{
					var isLocal = b.Space == SgtLandscapeBiome.SpaceType.Local;
					var matrix  = isLocal ? b.CalculateMatrix() : Matrix4x4.identity;
					var replace = b.Replace ? 1.0f : 0.0f;
					var count   = 0;

					foreach (var l in b.Layers)
					{
						if (l.Enabled)
						{
							AddDetailData(isLocal, matrix, l.GlobalIndex, l.GlobalTile, l.LocalTiling, l.LocalScale, l.Strata, l.HeightTexture, l.HeightMidpoint, l.HeightRange, b.Mask, b.MaskSharpness, b.MaskGlobalShift, b.MaskInvert, b.MaskDetail, b.MaskDetailTiling, b.MaskDetailOffset, replace);
							replace = 0.0f;
							count++;
						}
					}

					if (b.Replace && count == 0)
					{
						AddDetailData(isLocal, matrix, 0, 1, Vector2.one, Vector2.zero, b.Strata, null, 0.0f, 0.0f, b.Mask, b.MaskSharpness, b.MaskGlobalShift, b.MaskInvert, b.MaskDetail, b.MaskDetailTiling, b.MaskDetailOffset, 1.0f);
					}

					foreach (var l in b.TextureLayers)
					{
						if (l.Enabled)
						{
							AddTextureData(isLocal, matrix, l.AlbedoTexture, l.UseMinHeight, l.MinHeight, l.MinHeightFalloff, l.UseMaxHeight, l.MaxHeight, l.MaxHeightFalloff, l.UseMinSlope, l.MinSlope, l.MinSlopeFalloff, l.UseMaxSlope, l.MaxSlope, l.MaxSlopeFalloff, b.Mask, b.MaskSharpness, b.MaskInvert, b.MaskDetail, b.MaskDetailTiling, b.MaskDetailOffset, b.MaskGlobalShift, l.NormalTexture, l.StrataWeight);
						}
					}

					if (b.Color)
					{
						AddColorData(isLocal, matrix, b.Variation, b.Occlusion, b.Strata, b.GradientTexture, b.Blur, b.Offset, b.SmoothnessStrength, b.EmissionStrength, b.Mask, b.MaskSharpness, b.MaskGlobalShift, b.MaskInvert, b.MaskDetail, b.MaskDetailTiling, b.MaskDetailOffset, b.SmoothnessMidpoint, b.SmoothnessPower, b.EmissionMidpoint, b.EmissionPower);
					}
				}
				else if (feature is SgtLandscapeDetail d)
				{
					var isLocal = d.Space == SgtLandscapeDetail.SpaceType.Local;
					AddDetailData(isLocal, isLocal ? d.CalculateMatrix() : Matrix4x4.identity, d.GlobalIndex, d.GlobalTile, d.LocalTiling, d.LocalScale, d.Strata, d.HeightTexture, d.HeightMidpoint, d.HeightRange, d.Mask, d.MaskSharpness, d.MaskGlobalShift, d.MaskInvert, d.MaskDetail, d.MaskDetailTiling, d.MaskDetailOffset, d.Replace ? 0.0f : 1.0f);
				}
				else if (feature is SgtLandscapeFlatten f)
				{
					var fd = new FeatureData {
						A = new Vector4(f.TargetHeight, f.TargetStrata, f.FlattenHeight, f.FlattenStrata),
						C = new Vector4(SgtLandscapeTextures.GetMaskIndex(f.MaskTexture), 0, 0, f.MaskInvert ? 1 : 0)
					};

					if (f.Space == SgtLandscapeFlatten.SpaceType.Local) { fd.Matrix = f.CalculateMatrix(); tempLocalFlattens.Add(fd); } else if (f.Space == SgtLandscapeFlatten.SpaceType.Global) { tempGlobalFlattens.Add(fd); }
				}
				else if (feature is SgtLandscapeTexture t)
				{
					if (t.Space == SgtLandscapeTexture.SpaceType.Local || t.Space == SgtLandscapeTexture.SpaceType.Global)
					{
						var isLocal = t.Space == SgtLandscapeTexture.SpaceType.Local;
						AddTextureData(isLocal, isLocal ? t.CalculateMatrix() : Matrix4x4.identity, t.AlbedoTexture, t.UseMinHeight, t.MinHeight, t.MinHeightFalloff, t.UseMaxHeight, t.MaxHeight, t.MaxHeightFalloff, t.UseMinSlope, t.MinSlope, t.MinSlopeFalloff, t.UseMaxSlope, t.MaxSlope, t.MaxSlopeFalloff, t.Mask, t.MaskSharpness, t.MaskInvert, t.MaskDetail, t.MaskDetailTiling, t.MaskDetailOffset, t.MaskGlobalShift, t.NormalTexture, t.StrataWeight);
					}
				}
				else if (feature is SgtLandscapeColor c)
				{
					var isLocal = c.Space == SgtLandscapeColor.SpaceType.Local;
					AddColorData(isLocal, isLocal ? c.CalculateMatrix() : Matrix4x4.identity, c.Variation, c.Occlusion, c.Strata, c.GradientTexture, c.Blur, c.Offset, c.SmoothnessStrength, c.EmissionStrength, c.Mask, c.MaskSharpness, c.MaskGlobalShift, c.MaskInvert, c.MaskDetail, c.MaskDetailTiling, c.MaskDetailOffset, c.SmoothnessMidpoint, c.SmoothnessPower, c.EmissionMidpoint, c.EmissionPower);
				}
			}

			var totalFeatures = tempGlobalDetails.Count + tempLocalDetails.Count
			                  + tempGlobalFlattens.Count + tempLocalFlattens.Count
			                  + tempGlobalColors.Count + tempLocalColors.Count
			                  + tempGlobalTextures.Count + tempLocalTextures.Count;

			featureBuffer.EnsureCapacity(totalFeatures);

			var index = 0;
			featureRangeDetail.x  = index; index = CopyFeatures(tempGlobalDetails,  index, true); featureRangeDetail.y  = featureRangeDetail.z  = index; index = CopyFeatures(tempLocalDetails,  index); featureRangeDetail.w  = index;
			featureRangeFlatten.x = index; index = CopyFeatures(tempGlobalFlattens, index);       featureRangeFlatten.y = featureRangeFlatten.z = index; index = CopyFeatures(tempLocalFlattens, index); featureRangeFlatten.w = index;
			featureRangeColor.x   = index; index = CopyFeatures(tempGlobalColors,   index);       featureRangeColor.y   = featureRangeColor.z   = index; index = CopyFeatures(tempLocalColors,   index); featureRangeColor.w   = index;
			featureRangeTexture.x = index; index = CopyFeatures(tempGlobalTextures, index);       featureRangeTexture.y = featureRangeTexture.z = index; index = CopyFeatures(tempLocalTextures, index); featureRangeTexture.w = index;

			ApplyBlitFeatureData();
		}

		private static void CleanupStaticResources()
		{
			foreach (var landscape in AllLandscapes)
			{
				if (landscape != null)
				{
					landscape.CompleteAllPendingJobs();
					if (landscape.triangles.IsCreated)
					{
						landscape.Dispose();
					}
				}
			}

			while (PendingTriangle.Pool.Count > 0)
			{
				PendingTriangle.Pool.Pop().Dispose();
			}
			Visual.Pool.Clear();

			TryDisposeMeshData();

			CachedTopologyData.ClearAll();

			SgtLandscapeTextures.DisposeAll();
		}

		protected virtual void Dispose()
		{
			CompleteAllPendingJobs();

			OnDispose?.Invoke();

			foreach (var pending in PendingTriangle.Pool) pending.Dispose(); PendingTriangle.Pool.Clear();
			foreach (var batch in batches)                batch.Dispose();   batches.Clear();
			foreach (var storage in storages)             storage.Dispose(); storages.Clear();
			foreach (var pending in pendingTriangles)     { pending.Handle.Complete(); pending.Dispose(); } pendingTriangles.Clear();

			if (OnRemoveVisual != null)
			{
				foreach (var pair in visuals) OnRemoveVisual.Invoke(pair.Value);
			}

			visuals.Clear();
			Visual.Pool.Clear();

			rootPending?.Dispose(); rootPending = null;

			foreach (var feature in features) feature.Dispose();

			pendingUpdate.Complete();

			topology.Dispose();
			cameraPositions.Dispose();
			cameraPoints.Dispose();
			triangles.Dispose();
			createDiffs.Dispose();
			deleteDiffs.Dispose();
			statusDiffs.Dispose();
			activeHoleDatasNA.Dispose();
			activeHoleMatricesNA.Dispose();

			if (buffersCreated)
			{
				DestroyImmediate(tempBufferP);
				DestroyImmediate(tempBufferA);
				DestroyImmediate(tempBufferN);
				buffersCreated = false;
			}

			if (blitMaterial != null)
			{
				DestroyImmediate(blitMaterial);
				blitMaterial = null;
			}

			featureBuffer.Dispose();
		}

		public bool TryGetFirstObserverWorldPosition(ref Vector3 worldPosition)
		{
			return SgtVolumeCamera.TryGetFirstObserverWorldPosition(observers, ref worldPosition);
		}

		private void UpdateCameraPositions()
		{
			SgtVolumeCamera.GetObserverPositions(observers, cameraPositions, transform);

			if (cameraPoints.Count != cameraPositions.Length)
			{
				cameraPoints.Dispose();
				cameraPoints = new PendingPoints(cameraPositions.Length);
			}

			cameraPoints.Points.CopyFrom(cameraPositions.AsArray());
		}

		private bool UpdateDiffs(float budget)
		{
			var maxTicks = budget > 0.0f ? (long)(System.Diagnostics.Stopwatch.Frequency * budget) : long.MaxValue;

			stopwatch.Restart();

			for (var i = createDiffs.Length - 1; i >= 0; i--)
			{
				var triangle = createDiffs[i]; createDiffs.RemoveAt(i);
				pendingTriangles.Add(Schedule(triangle));

				if (stopwatch.ElapsedTicks >= maxTicks) return false;
			}

			for (var i = pendingTriangles.Count - 1; i >= 0; i--)
			{
				var pendingTriangle = pendingTriangles[i];

				if (pendingTriangle.Handle.IsCompleted || budget < 0.0f)
				{
					pendingTriangles.RemoveAt(i);
					CompleteAndAddVisual(pendingTriangle);

					if (pendingTriangle.Triangle.Split == false) statusDiffs.Add(pendingTriangle.Triangle);
					if (stopwatch.ElapsedTicks >= maxTicks)      return false;
				}
			}

			if (createDiffs.Length == 0 && pendingTriangles.Count == 0)
			{
				foreach (var triangle in deleteDiffs)
				{
					HideVisual(triangle.Hash);
					RemoveVisual(triangle.Hash);
				}

				foreach (var triangle in statusDiffs)
				{
					if (triangle.Split) HideVisual(triangle.Hash); else ShowVisual(triangle.Hash);
				}

				deleteDiffs.Clear();
				statusDiffs.Clear();

				return true;
			}

			return false;
		}

		/// <summary>This method will force the LOD to update now, rather than slowly over time.</summary>
		[ContextMenu("Force Update LOD")]
		public void ForceUpdateLOD()
		{
			CompleteAllPendingJobs();

#if UNITY_EDITOR
			UpdateLod(Application.isPlaying ? detail : editorDetail, boostMultiplier, int.MaxValue);
#else
			UpdateLod(detail, boostMultiplier, int.MaxValue);
#endif
		}

		private void UpdateLod(float detail, float detailBoost, int maxSteps, float budget = -1.0f)
		{
			if (IsActivated == false) return;

			if (pendingUpdate.Running == false && UpdateDiffs(budget))
			{
				UpdateCameraPositions();
				UpdateHoleData();
				pendingUpdate.Schedule(ScheduleUpdateTriangles(detail, boostMultiplier, maxSteps));
			}

			if (pendingUpdate.Running && (pendingUpdate.Handle.IsCompleted || budget < 0.0f))
			{
				pendingUpdate.Complete();
				UpdateDiffs(budget);
			}
		}

#if UNITY_EDITOR
		private int childrenHash;

		private void UpdateChildrenHash()
		{
			var oldHash = childrenHash;
			childrenHash = 0;

			UpdateChildrenHash(transform);

			if (childrenHash != oldHash) MarkForRebuild();
		}

		private void UpdateChildrenHash(Transform t)
		{
			for (var i = 0; i < t.childCount; i++)
			{
				var child = t.GetChild(i);

				if (child.GetComponent<SgtLandscapeFeature>() != null)
				{
					childrenHash = childrenHash * 31 + child.localPosition.GetHashCode();
					childrenHash = childrenHash * 31 + child.localRotation.GetHashCode();
					childrenHash = childrenHash * 31 + child.localScale.GetHashCode();
				}

				if (child.GetComponent<SgtLandscapePrefabSpawner>() == null && child.name.StartsWith("Colliders") == false)
				{
					UpdateChildrenHash(child);
				}
			}
		}
#endif

		protected virtual void Start()
		{
			if (triangles.IsCreated) Dispose();
			TryGenerateMeshData();
		}

		public void RegisterCave(SgtLandscapeCave cave)
		{
			caves.Add(cave);
		}

		public void UnregisterCave(SgtLandscapeCave cave)
		{
			caves.Remove(cave);
		}

		public void CompleteAllPendingJobs()
		{
			foreach (var pending in pendingTriangles) pending.Handle.Complete();
			pendingUpdate.Complete();
		}

		private void UpdateHoleData()
		{
			activeHoleCount = 0;

			foreach (var cave in caves)
			{
				if (cave.isActiveAndEnabled && cave.SpawnedInstance != null)
				{
					foreach (var entrance in cave.SpawnedInstance.Entrances)
					{
						if (entrance == null) continue;
						if (activeHoleCount >= HOLES_CAPACITY) goto Done;

						var shape  = (int)entrance.Shape;
						var matrix = entrance.EntranceMatrix;

						activeHoleDatasNA[activeHoleCount]    = new float4(shape, 0.0f, 0.0f, 0.0f);
						activeHoleMatricesNA[activeHoleCount] = matrix;

						featureBuffer.EnsureCapacity(activeHoleCount + 1);
						featureBuffer.SetHole(activeHoleCount, shape, (float4x4)matrix);

						activeHoleCount++;
					}
				}
			}
		Done:
			featureBuffer.Apply(blitMaterial);
		}

		protected virtual void LateUpdate()
		{
#if UNITY_EDITOR
			UpdateChildrenHash();
#endif
			var newSnowHash = sky != null ? sky.CalculateSnowHash() : 0;

			if (newSnowHash != snowHash) MarkForRebuild();
			if (markForRebuild || triangles.IsCreated == false) Rebuild();

#if UNITY_EDITOR
			if (Application.isPlaying) UpdateLod(detail, boostMultiplier, lodSteps, lodBudget);
#else
			UpdateLod(detail, boostMultiplier, lodSteps, lodBudget);
#endif
			DrawTriangles();

			if (useSpawnAnchor) UpdateAnchor();
		}

		protected abstract Bounds GetWorldBounds();

		private void DrawTriangles()
		{
			var o2w         = RemoveTranslation(transform.localToWorldMatrix);
			var w2o         = RemoveTranslation(transform.worldToLocalMatrix);
			var localOffset = transform.InverseTransformVector(transform.position);

			var settings = new RenderParams(material) {
				worldBounds       = GetWorldBounds(),
				layer             = gameObject.layer,
				camera            = null,
				shadowCastingMode = castShadows ? UnityEngine.Rendering.ShadowCastingMode.On : UnityEngine.Rendering.ShadowCastingMode.Off,
				receiveShadows    = receiveShadows
			};

			var primaryCamera = SgtVolumeCamera.GetPrimaryCamera();

			if (compressBounds && primaryCamera != null)
			{
				settings.worldBounds = SgtVolumeRenderer.ScaleToFarClipPlane(settings.worldBounds, primaryCamera);
			}

			for (var i = batches.Count - 1; i >= 0; i--)
			{
				var batch = batches[i];

				if (batch.IsDirty)
				{
					if (batch.Count > 0)
					{
						batch.Properties.SetVectorArray(_CwOrigins, batch.Origins);
						batch.Properties.SetVectorArray(_CwPositionsA, batch.PositionsA);
						batch.Properties.SetVectorArray(_CwPositionsB, batch.PositionsB);
						batch.Properties.SetVectorArray(_CwPositionsC, batch.PositionsC);
						batch.IsDirty = false;
					}
					else
					{
						batches.RemoveAt(i);
						batch.Dispose();
						continue;
					}
				}

				batch.Properties.SetMatrix(_CwObjectToWorld, o2w);
				batch.Properties.SetMatrix(_CwWorldToObject, w2o);
				batch.Properties.SetVector(_CwOffset, localOffset);

				if (sky != null) sky.ApplyLandscapeSnowColor(batch.Properties);
				else             SgtSky.ClearLandscapeSnowColor(batch.Properties);

				UpdateBatchBeforeRender(batch);

				settings.matProps = batch.Properties;

				Graphics.RenderMeshPrimitives(settings, visualBlitMesh, 0, batch.Count);
			}
		}

		protected abstract void UpdateBatchBeforeRender(Batch batch);

		private static Matrix4x4 RemoveTranslation(Matrix4x4 matrix)
		{
			matrix.m03 = matrix.m13 = matrix.m23 = 0.0f;
			return matrix;
		}

#if UNITY_EDITOR
		[System.NonSerialized] protected List<float3x3> gizmoTriangles = new List<float3x3>();
		[System.NonSerialized] protected List<float3>   gizmoObservers = new List<float3>();

		protected virtual void OnDrawGizmosSelected()
		{
			Gizmos.matrix = transform.localToWorldMatrix;

			if (IsActivated == false) return;

			if (pendingUpdate.Running == false)
			{
				gizmoTriangles.Clear();
				gizmoObservers.Clear();

				foreach (var triangle in triangles)
				{
					if (triangle.Split == false)
					{
						gizmoTriangles.Add(new float3x3((float3)triangle.PositionA, (float3)triangle.PositionB, (float3)triangle.PositionC));
					}
				}

				foreach (var cameraPosition in cameraPositions) gizmoObservers.Add((float3)cameraPosition);

				UpdateGizmoTriangles();
			}

			foreach (var t in gizmoTriangles)
			{
				Gizmos.DrawLine(t.c0, t.c1);
				Gizmos.DrawLine(t.c1, t.c2);
				Gizmos.DrawLine(t.c2, t.c0);
			}

			foreach (var p in gizmoObservers) Gizmos.DrawWireSphere(p, 0.1f);
		}

		protected virtual void UpdateGizmoTriangles()
		{
		}
#endif
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Landscape
{
	using CW.Common;

	class SgtAssetPostprocessor : UnityEditor.AssetPostprocessor
	{
		static void OnPostprocessAllAssets(string[] importedAssets, string[] deletedAssets, string[] movedAssets, string[] movedFromAssetPaths)
		{
			foreach (var landscape in SgtLandscape.AllLandscapes) landscape.MarkForRebuild();
		}
	}

	public class SgtLandscape_Editor : CwEditor
	{
		private static bool expandBundle;

		protected override void OnInspector()
		{
			SgtLandscape tgt; SgtLandscape[] tgts; GetTargets(out tgt, out tgts);

			var markForRebuild = false;

			if (Any(tgts, t => t.GetComponent<SgtLandscapeCollider>() == null) && Button("Add Collider"))
			{
				Each(tgts, t => { if (t.GetComponent<SgtLandscapeCollider>() == null) t.gameObject.AddComponent<SgtLandscapeCollider>(); }, true);
			}

			if (Button("Add Detail"))         Each(tgts, t => AddChildComponent<SgtLandscapeDetail>(t), true);
			if (Button("Add Flatten"))        Each(tgts, t => AddChildComponent<SgtLandscapeFlatten>(t), true);
			if (Button("Add Color"))          Each(tgts, t => AddChildComponent<SgtLandscapeColor>(t), true);
			if (Button("Add Texture"))        Each(tgts, t => AddChildComponent<SgtLandscapeTexture>(t), true);
			if (Button("Add Biome"))          Each(tgts, t => AddChildComponent<SgtLandscapeBiome>(t), true);
			if (Button("Add Prefab Spawner")) Each(tgts, t => AddChildComponent<SgtLandscapePrefabSpawner>(t), true);
			if (Button("Add Static Spawner")) Each(tgts, t => AddChildComponent<SgtLandscapeStaticSpawner>(t), true);
			if (Button("Force Update LOD"))   Each(tgts, t => t.ForceUpdateLOD(), true);

			Separator();

			Draw("editorDetail", "This allows you to control the LOD detail while in edit mode.");
			BeginError(Any(tgts, t => t.InitDetail > t.Detail));
				Draw("initDetail", "When entering play mode or running the actual game, the landscape will initialize with this level of detail.\n\nNOTE: 0 means it will initialize with the minimum amount of triangles, and will generate very quickly.\n\nHigher values will make the planet immediately look better, but may cause the scene to freeze until it's generated.");
			EndError();
			BeginError(Any(tgts, t => t.Detail <= 0.0f));
				Draw("detail", "The overall detail of the landscape relative to the camera distance. The higher you set this, the more triangles it will have.");
			EndError();
			Draw("boostMultiplier", "This allows you to boost the detail of lower LOD stages, so the landscape detail doesn't go too low.");
			BeginError(Any(tgts, t => t.MinimumTriangleSize <= 0.0f));
				Draw("minimumTriangleSize", "The maximum LOD depth this landscape can have.");
			EndError();
			Draw("lodBudget", "The maximum amount of seconds we can budget for LOD.");
			Draw("lodSteps", "The maximum LOD chunks that can be generated between each LOD change.");
			Draw("useSpawnAnchor", "If you spawn objects on a massive planet, their positions can degrade from floating point precision. If you enable this, then they will spawn on a separate GameObject in the scene root.");
			Draw("observers", "The landscape LOD will be based on these transform positions.\n\nNone/null = The GameObject with the <b>MainCamera</b> tag will be used.");

			Separator();

			BeginError(Any(tgts, t => t.Material == null));
				Draw("material", "The landscape will be rendered using this Material.\n\nNOTE: This material must use a shader based on the SGT/Landscape shader.");
			EndError();
			if (DrawVector4("globalSizes", "To support massive planets, the global detail/biome UV sizes must be baked into the mesh. This allows you to set up to 4 different tile sizes."))
			{
				markForRebuild = true;
			}
			Draw("castShadows", "Should the landscape cast Unity built-in shadows?");
			Draw("receiveShadows", "Should the landscape receive Unity's built-in shadows?");
			Draw("compressBounds", "Scale the render bounds to be within range of the camera?");

			Separator();

			expandBundle = UnityEditor.EditorGUILayout.Foldout(expandBundle, "Global Texture Bundle");
			if (expandBundle)
			{
				BeginIndent();
				SgtLandscapeTextures.DrawInspector(this, ref markForRebuild);
				EndIndent();
			}

			if (markForRebuild) Each(tgts, t => t.MarkForRebuild());
		}

		public static Texture2D Randomize(Texture2D current, ref bool markForRebuild)
		{
			if (current != null)
			{
				var currentPath = UnityEditor.AssetDatabase.GetAssetPath(current);
				var guids       = UnityEditor.AssetDatabase.FindAssets("t:Texture2D", new string[] { System.IO.Path.GetDirectoryName(currentPath) });

				if (guids.Length > 0)
				{
					var path = UnityEditor.AssetDatabase.GUIDToAssetPath(guids[UnityEngine.Random.Range(0, guids.Length)]);
					var next = UnityEditor.AssetDatabase.LoadAssetAtPath<Texture2D>(path);

					if (current != next)
					{
						current        = next;
						markForRebuild = true;
					}
				}
			}

			return current;
		}

		private static T AddChildComponent<T>(SgtLandscape tgt) where T : Component
		{
			var child     = new GameObject(typeof(T).Name);
			child.transform.SetParent(tgt.transform, false);
			var component = child.AddComponent<T>();

			CW.Common.CwHelper.SelectAndPing(component);

			return component;
		}

		public static float Randomize01(float current, ref bool markForRebuild)
		{
			current        = UnityEngine.Random.Range(0.0f, 1.0f);
			markForRebuild = true;
			return current;
		}
	}
}
#endif
using UnityEngine;
using CW.Common;
using System.Collections.Generic;
using Unity.Collections;
using Unity.Mathematics;
using Unity.Jobs;
using SpaceGraphicsToolkit.Landscape;
using SpaceGraphicsToolkit.Sky;
using SpaceGraphicsToolkit.Cloud;
using SpaceGraphicsToolkit.Volumetrics;
using SpaceGraphicsToolkit.LightAndShadow;

namespace SpaceGraphicsToolkit.Ocean
{
	/// <summary>This component can be used to render oceans for your planets.</summary>
	[ExecuteInEditMode]
	[AddComponentMenu("Space Graphics Toolkit/SGT Ocean")]
	public partial class SgtOcean : SgtVolumeEffect, CwChild.IHasChildren
	{
		/// <summary>The material used to render the fluid surface.
		/// NOTE: This must use the <b>SGT/Ocean</b> shader.</summary>
		public Material Material { set { material = value; } get { return material; } } [SerializeField] private Material material;

		/// <summary>If you want atmospheric effects to apply to this ocean, drag and drop it into here.</summary>
		public SgtSky Sky
		{
			set
			{
				if (sky != value)
				{
					if (sky != null) sky.OnPreDraw -= HandlePreDraw;
					sky = value;
					if (sky != null) sky.OnPreDraw += HandlePreDraw;
				}
			}
			get { return sky; }
		}
		[SerializeField] private SgtSky sky;

		/// <summary>The radius of the ocean.</summary>
		public float Radius { set { radius = value; } get { return radius; } } [SerializeField] private float radius = 50.0f;

		/// <summary>The overall detail of the ocean relative to the camera distance. The higher you set this, the more triangles it will have.</summary>
		public float Detail { set { detail = value; } get { return detail; } } [SerializeField] [Range(0.01f, 5.0f)] private float detail = 1.2f;

		/// <summary>The density of the fluid used for buoyancy in kg/m^3 (seawater = 1025).</summary>
		public float FluidDensity { set { fluidDensity = value; } get { return fluidDensity; } } [SerializeField] private float fluidDensity = 1025.0f;

		/// <summary>If you want cloud shadows to appear on the surface of the ocean, specify them here.</summary>
		public SgtCloud Cloud { set { cloud = value; } get { return cloud; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("cloudShadow")] protected SgtCloud cloud;

		/// <summary>This allows you to offset the camera distance in world space when rendering the ocean, giving you fine control over the render order.</summary>
		public float CameraOffset { set { cameraOffset = value; } get { return cameraOffset; } } [SerializeField] private float cameraOffset = 0.1f;

		/// <summary>The contrast of the ocean color grading.</summary>
		public float Contrast { set { contrast = value; } get { return contrast; } } [SerializeField] [Range(0.0f, 3.0f)] private float contrast = 1.0f;

		/// <summary>The saturation of the ocean color grading.</summary>
		public float Saturation { set { saturation = value; } get { return saturation; } } [SerializeField] [Range(0.0f, 3.0f)] private float saturation = 1.0f;

		/// <summary>The color of the fluid when viewed from above the surface.</summary>
		public Color SurfaceColor { set { surfaceColor = value; } get { return surfaceColor; } } [SerializeField] private Color surfaceColor = new Color(0.007843138f, 0.3647059f, 0.5019608f);

		/// <summary>The color of the sub surface scattering. Alpha controls strength.</summary>
		public Color SurfaceScattering { set { surfaceScattering = value; } get { return surfaceScattering; } } [SerializeField] private Color surfaceScattering = new Color(0.19f, 0.84f, 0.78f, 0.5f);

		/// <summary>The density of the water when viewed from above the surface.</summary>
		public float SurfaceDensity { set { surfaceDensity = value; } get { return surfaceDensity; } } [SerializeField] private float surfaceDensity = 0.5f;

		/// <summary>The PBR smoothness of the surface material.</summary>
		public float SurfaceSmoothness { set { surfaceSmoothness = value; } get { return surfaceSmoothness; } } [SerializeField] [Range(0.0f, 1.0f)] private float surfaceSmoothness = 0.9f;

		/// <summary>This allows you to control how much the smoothness value can be reduced by clouds in the way.</summary>
		public float SurfaceSmoothnessOcclusion { set { surfaceSmoothnessOcclusion = value; } get { return surfaceSmoothnessOcclusion; } } [SerializeField] [Range(0.0f, 1.0f)] private float surfaceSmoothnessOcclusion;

		/// <summary>This allows you to control the LOD used by <b>SurfaceSmoothnessOcclusion</b>.</summary>
		public int SurfaceSmoothnessLod { set { surfaceSmoothnessLod = value; } get { return surfaceSmoothnessLod; } } [SerializeField] [Range(0, 8)] private int surfaceSmoothnessLod;

		/// <summary>The inner radius threshold below which the camera is fully submerged underwater.</summary>
		public float UnderwaterRadius { set { underwaterRadius = value; } get { return underwaterRadius; } } [SerializeField] private float underwaterRadius = 0.5f;

		/// <summary>The distance from the camera the cloud shadow calculations will use. This should approximately be the underwater fog distance (4.6 * density).</summary>
		public float UnderwaterShadowRange { set { underwaterShadowRange = value; } get { return underwaterShadowRange; } } [SerializeField] private float underwaterShadowRange = 10.0f;

		/// <summary>The maximum +- height displacement of the waves in meters.</summary>
		public float WavesAmplitude { set { wavesAmplitude = value; } get { return wavesAmplitude; } } [SerializeField] [Range(0.0f, 20.0f)] private float wavesAmplitude = 0.2f;

		/// <summary>How choppy the waves are.</summary>
		public float WavesSteepness { set { wavesSteepness = value; } get { return wavesSteepness; } } [SerializeField] [Range(0.01f, 0.5f)] private float wavesSteepness = 0.05f;

		/// <summary>How fast the waves animate.</summary>
		public float WavesSpeed { set { wavesSpeed = value; } get { return wavesSpeed; } } [SerializeField] [Range(0.0f, 1.0f)] private float wavesSpeed = 0.3f;

		/// <summary>The amount of combined wave layers.</summary>
		public int WavesQuality { set { wavesQuality = value; } get { return wavesQuality; } } [SerializeField] [Range(1, 3)] private int wavesQuality = 3;

		/// <summary>The direction of the wind in world space.</summary>
		public Vector3 WindDirection { set { windDirection = value; } get { return windDirection; } } [SerializeField] private Vector3 windDirection = Vector3.forward;

		/// <summary>The speed of the wind in meters.</summary>
		public float WindSpeed { set { windSpeed = value; } get { return windSpeed; } } [SerializeField] private float windSpeed;

		/// <summary>The size of the shore texture in world space.</summary>
		public float ShoreScale { set { shoreScale = value; } get { return shoreScale; } } [SerializeField] private float shoreScale = 1.0f;

		/// <summary>The animation speed of the shore.</summary>
		public float ShoreSpeed { set { shoreSpeed = value; } get { return shoreSpeed; } } [SerializeField] [Range(0.0f, 2.0f)] private float shoreSpeed = 0.75f;

		/// <summary>Apply fine FFT surface detail to the ocean?</summary>
		public bool Chop { set { chop = value; } get { return chop; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("micro")] private bool chop = true;

		/// <summary>The 3D FFT wave texture for surface chop.
		/// RG = Slope, B = Crest Curvature, A = Foam</summary>
		public Texture3D ChopTexture { set { chopTexture = value; } get { return chopTexture; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("microTexture")] private Texture3D chopTexture;

		/// <summary>The base size of the smallest chop octave in world space.</summary>
		public float ChopScale { set { chopScale = value; } get { return chopScale; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("microScale")] private float chopScale = 0.5f;

		/// <summary>The maximum distance in world space where chop detail remains visible.</summary>
		public float ChopDistance { set { chopDistance = value; } get { return chopDistance; } } [SerializeField] private float chopDistance = 500.0f;

		/// <summary>The animation speed of the chop detail.</summary>
		public float ChopSpeed { set { chopSpeed = value; } get { return chopSpeed; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("microSpeed")] [Range(0.0f, 2.0f)] private float chopSpeed = 0.75f;

		/// <summary>The chop detail strength will be multiplied by this.</summary>
		public float ChopStrength { set { chopStrength = value; } get { return chopStrength; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("microStrength")] [Range(0.01f, 1.0f)] private float chopStrength = 0.25f;

		/// <summary>Apply rain ripples to the ocean surface?</summary>
		public bool Ripples { set { ripples = value; } get { return ripples; } } [SerializeField] private bool ripples;

		/// <summary>The ripples texture strength will be multiplied by this.</summary>
		public float RipplesStrength { set { ripplesStrength = value; } get { return ripplesStrength; } } [SerializeField] [Range(0.0f, 2.0f)] private float ripplesStrength = 0.5f;

		/// <summary>Ocean rendering can look bad at extreme distances, so fade it out.
		/// NOTE: If you enable this, your landscape should use the <b>OceanFade</b> setting.</summary>
		public bool Fade { set { fade = value; } get { return fade; } } [SerializeField] private bool fade;

		/// <summary>The ocean will completely disappear at this distance in world space.</summary>
		public float FadeDistance { set { fadeDistance = value; } get { return fadeDistance; } } [SerializeField] private float fadeDistance = 200.0f;

		/// <summary>The deep ocean surface effect will be fully revealed at this distance in world space.</summary>
		public float FadeDeepDistance { set { fadeDeepDistance = value; } get { return fadeDeepDistance; } } [SerializeField] private float fadeDeepDistance = 10000.0f;

		/// <summary>The deep ocean surface effect will have this density.</summary>
		public float FadeDeepDensity { set { fadeDeepDensity = value; } get { return fadeDeepDensity; } } [SerializeField] private float fadeDeepDensity = 0.1f;

		/// <summary>The light source for the caustics.</summary>
		public SgtLight CausticsLight { set { causticsLight = value; } get { return causticsLight; } } [SerializeField] private SgtLight causticsLight;

		/// <summary>The size of the caustics texture in world space.</summary>
		public float CausticsScale { set { causticsScale = value; } get { return causticsScale; } } [SerializeField] private float causticsScale = 1.0f;

		/// <summary>The animation speed of the caustics.</summary>
		public float CausticsSpeed { set { causticsSpeed = value; } get { return causticsSpeed; } } [SerializeField] [Range(0.0f, 2.0f)] private float causticsSpeed = 0.05f;

		[System.NonSerialized] private static Texture3D noiseTex;
		[System.NonSerialized] private static bool      noiseTexCreated;

		[System.NonSerialized] private MaterialPropertyBlock properties;
		[System.NonSerialized] private float                 landscapeOpacity = -0.01f;
		[System.NonSerialized] private float                 currentSurfaceSmoothness;
		[System.NonSerialized] private Material              blitMaterial;

		[System.NonSerialized] private NativeList<double3>  cameraPositions;
		[System.NonSerialized] private NativeList<Triangle> topology;
		[System.NonSerialized] private NativeList<Triangle> triangles;
		[System.NonSerialized] private NativeList<Triangle> createDiffs;
		[System.NonSerialized] private NativeList<Triangle> deleteDiffs;
		[System.NonSerialized] private NativeList<Triangle> statusDiffs;

		[System.NonSerialized] private JobHandle updateHandle;
		[System.NonSerialized] private bool      updateRunning;

		[System.NonSerialized] private List<Batch>                     batches         = new List<Batch>();
		[System.NonSerialized] private Dictionary<TriangleHash, Batch> triangleBatches = new Dictionary<TriangleHash, Batch>();

		[System.NonSerialized] private Matrix4x4 shoreMatrixA,    shoreMatrixB;
		[System.NonSerialized] private float     shoreBlend    = -1.0f;
		[System.NonSerialized] private Matrix4x4 chopMatrixA,     chopMatrixB;
		[System.NonSerialized] private float     chopBlend     = -1.0f, chopPosition;
		[System.NonSerialized] private Matrix4x4 causticsMatrixA, causticsMatrixB;
		[System.NonSerialized] private float     causticsBlend = -1.0f, causticsPosition;

		private static LinkedList<SgtOcean> AllOceans = new LinkedList<SgtOcean>();

		[System.NonSerialized] private LinkedListNode<SgtOcean> node;
		[System.NonSerialized] private Vector3                  expectedPosition;

		// Shared Ocean Shader IDs
		private static readonly int _SGT_OceanOffset             = Shader.PropertyToID("_SGT_OceanOffset");
		private static readonly int _SGT_OceanRadius             = Shader.PropertyToID("_SGT_OceanRadius");
		private static readonly int _SGT_OceanToWorld            = Shader.PropertyToID("_SGT_OceanToWorld");
		private static readonly int _SGT_WorldToOcean            = Shader.PropertyToID("_SGT_WorldToOcean");
		private static readonly int _SGT_OceanOrigins            = Shader.PropertyToID("_SGT_OceanOrigins");
		private static readonly int _SGT_OceanPositionsA         = Shader.PropertyToID("_SGT_OceanPositionsA");
		private static readonly int _SGT_OceanPositionsB         = Shader.PropertyToID("_SGT_OceanPositionsB");
		private static readonly int _SGT_OceanPositionsC         = Shader.PropertyToID("_SGT_OceanPositionsC");
		private static readonly int _SGT_OceanShoreMatrixA       = Shader.PropertyToID("_SGT_OceanShoreMatrixA");
		private static readonly int _SGT_OceanShoreMatrixB       = Shader.PropertyToID("_SGT_OceanShoreMatrixB");
		private static readonly int _SGT_OceanShoreBlend         = Shader.PropertyToID("_SGT_OceanShoreBlend");
		private static readonly int _SGT_OceanCausticsMatrixA    = Shader.PropertyToID("_SGT_OceanCausticsMatrixA");
		private static readonly int _SGT_OceanCausticsMatrixB    = Shader.PropertyToID("_SGT_OceanCausticsMatrixB");
		private static readonly int _SGT_OceanCausticsBlend      = Shader.PropertyToID("_SGT_OceanCausticsBlend");
		private static readonly int _SGT_OceanCausticsDirection  = Shader.PropertyToID("_SGT_OceanCausticsDirection");
		private static readonly int _SGT_OceanSphereData         = Shader.PropertyToID("_SGT_OceanSphereData");
		private static readonly int _SGT_OceanPlaneData          = Shader.PropertyToID("_SGT_OceanPlaneData");
		private static readonly int _SGT_OceanNoiseTex           = Shader.PropertyToID("_SGT_OceanNoiseTex");
		private static readonly int _SGT_OceanFadeOpacity        = Shader.PropertyToID("_SGT_OceanFadeOpacity");
		private static readonly int _SGT_OceanWaveInvAmplitude   = Shader.PropertyToID("_SGT_OceanWaveInvAmplitude");
		private static readonly int _SGT_OceanWaveDataA          = Shader.PropertyToID("_SGT_OceanWaveDataA");
		private static readonly int _SGT_OceanWaveDataB          = Shader.PropertyToID("_SGT_OceanWaveDataB");

		// Ocean Surface & Blit Shader IDs
		private static readonly int _SGT_OceanContrast           = Shader.PropertyToID("_SGT_OceanContrast");
		private static readonly int _SGT_OceanSaturation         = Shader.PropertyToID("_SGT_OceanSaturation");
		private static readonly int _SGT_OceanFadeDensity        = Shader.PropertyToID("_SGT_OceanFadeDensity");
		private static readonly int _SGT_OceanUnderwaterDistance = Shader.PropertyToID("_SGT_OceanUnderwaterDistance");
		private static readonly int _SGT_OceanSurfaceColor       = Shader.PropertyToID("_SGT_OceanSurfaceColor");
		private static readonly int _SGT_OceanSurfaceScattering  = Shader.PropertyToID("_SGT_OceanSurfaceScattering");
		private static readonly int _SGT_OceanSurfaceDensity     = Shader.PropertyToID("_SGT_OceanSurfaceDensity");
		private static readonly int _SGT_OceanSurfaceSmoothness  = Shader.PropertyToID("_SGT_OceanSurfaceSmoothness");
		private static readonly int _SGT_ChopTexture             = Shader.PropertyToID("_SGT_ChopTexture");
		private static readonly int _SGT_ChopMatrixA             = Shader.PropertyToID("_SGT_ChopMatrixA");
		private static readonly int _SGT_ChopMatrixB             = Shader.PropertyToID("_SGT_ChopMatrixB");
		private static readonly int _SGT_ChopBlend               = Shader.PropertyToID("_SGT_ChopBlend");
		private static readonly int _SGT_ChopData                = Shader.PropertyToID("_SGT_ChopData");
		private static readonly int _SGT_RipplesStrength         = Shader.PropertyToID("_SGT_RipplesStrength");
		private static readonly int _SGT_WCam                    = Shader.PropertyToID("_SGT_WCam");

		protected static readonly int _SGT_UnderwaterShadowRange = Shader.PropertyToID("_SGT_UnderwaterShadowRange");

		public Texture3D NoiseTex
		{
			get
			{
				if (noiseTexCreated == false)
				{
					noiseTex           = new Texture3D(16, 16, 16, TextureFormat.R8, false);
					noiseTex.hideFlags = HideFlags.DontSave;
					noiseTex.wrapMode  = TextureWrapMode.Repeat;

					var pixels = new NativeArray<byte>(noiseTex.width * noiseTex.height * noiseTex.depth, Allocator.Temp);
					var rng    = new Unity.Mathematics.Random(1337);

					for (var i = 0; i < pixels.Length; i++)
					{
						pixels[i] = (byte)rng.NextInt(0, 256);
					}

					noiseTex.SetPixelData(pixels, 0);
					noiseTex.Apply(false, true);

					noiseTexCreated = true;
				}

				return noiseTex;
			}
		}

		public float LandscapeOpacity         { get { return landscapeOpacity; } }
		public float CurrentSurfaceSmoothness { get { return currentSurfaceSmoothness; } }

		/// <summary>This method returns the nearest <b>SgtOcean</b> to the specified world point.</summary>
		public static SgtOcean FindNearest(Vector3 worldPosition)
		{
			var bestDistance = float.PositiveInfinity;
			var bestInstance = default(SgtOcean);

			foreach (var ocean in AllOceans)
			{
				var distance = math.abs(ocean.CalculateWorldAltitude(worldPosition));

				if (distance < bestDistance)
				{
					bestDistance = distance;
					bestInstance = ocean;
				}
			}

			return bestInstance;
		}

		public bool HasChild(CwChild child) { return false; }

		public void RandomizeHue()
		{
			Color.RGBToHSV(surfaceColor, out var h, out var s, out var v);
			surfaceColor = Color.HSVToRGB(UnityEngine.Random.value, s, v);
		}

		public void ApplyCloudShadowSettings(MaterialPropertyBlock properties)
		{
			if (cloud != null)
			{
				cloud.ApplyShadowSettings(properties);
				properties.SetFloat(_SGT_UnderwaterShadowRange, underwaterShadowRange);
			}
		}

		/// <summary>This will tell you the +- altitude of the input worldPoint relative to the surface of the ocean without displacement.</summary>
		public float CalculateWorldAltitude(Vector3 worldPoint)
		{
			var localPoint   = transform.InverseTransformPoint(worldPoint);
			var localSurface = localPoint.normalized * radius;
			var worldSurface = transform.TransformPoint(localSurface);

			return Vector3.Distance(worldPoint, worldSurface) * Mathf.Sign(localPoint.magnitude - radius);
		}

		public static SgtOcean Create(int layer = 0, Transform parent = null)
		{
			return Create(layer, parent, Vector3.zero, Quaternion.identity, Vector3.one);
		}

		public static SgtOcean Create(int layer, Transform parent, Vector3 localPosition, Quaternion localRotation, Vector3 localScale)
		{
			return CwHelper.CreateGameObject("Ocean", layer, parent, localPosition, localRotation, localScale).AddComponent<SgtOcean>();
		}

		protected override void OnEnable()
		{
			node = AllOceans.AddLast(this);

			base.OnEnable();

			topology        = new NativeList<Triangle>(8, AllocatorManager.Persistent);
			cameraPositions = new NativeList<double3>(1, AllocatorManager.Persistent);
			triangles       = new NativeList<Triangle>(1024, AllocatorManager.Persistent);
			createDiffs     = new NativeList<Triangle>(1024, AllocatorManager.Persistent);
			deleteDiffs     = new NativeList<Triangle>(1024, AllocatorManager.Persistent);
			statusDiffs     = new NativeList<Triangle>(1024, AllocatorManager.Persistent);

			if (properties == null) properties = new MaterialPropertyBlock();
			if (sky != null)        sky.OnPreDraw += HandlePreDraw;

			InitializeWaves();
		}

		protected override void OnDisable()
		{
			base.OnDisable();

			if (sky != null) sky.OnPreDraw -= HandlePreDraw;

			if (updateRunning == true)
			{
				updateHandle.Complete();
				updateRunning = false;
			}

			topology.Dispose();
			cameraPositions.Dispose();
			triangles.Dispose();
			createDiffs.Dispose();
			deleteDiffs.Dispose();
			statusDiffs.Dispose();

			foreach (var batch in batches) Batch.Pool.Push(batch);
			batches.Clear();
			triangleBatches.Clear();

			DisposeWaves();

			AllOceans.Remove(node);
			node = null;
		}

		private void UpdatePosition()
		{
			var newPosition = transform.position;

			if (newPosition != expectedPosition)
			{
				var deltaPos = expectedPosition - newPosition;
				var deltaMat = Matrix4x4.Translate(deltaPos);

				expectedPosition = newPosition;

				chopMatrixA     *= deltaMat;
				chopMatrixB     *= deltaMat;
				shoreMatrixA    *= deltaMat;
				shoreMatrixB    *= deltaMat;
				causticsMatrixA *= deltaMat;
				causticsMatrixB *= deltaMat;

				wavePendingDelta -= deltaPos;
			}
		}

		private void ScheduleUpdate(float detail)
		{
			SgtVolumeCamera.GetObserverPositions(null, cameraPositions, transform);

			var topologyJob = new CreateTopologyJob_Sphere { Radius = radius, Topology = topology };
			updateHandle    = topologyJob.Schedule();

			var trianglesJob = new UpdateTrianglesJob
			{
				Topology        = topology,
				CameraPositions = cameraPositions,
				CameraDetailSq  = 1.0f / (detail * detail),
				Deform          = DeformType.Sphere,
				Radius          = radius,
				MaxDepth        = 60,
				MaxSteps        = 100,
				Triangles       = triangles,
				CreateDiffs     = createDiffs,
				DeleteDiffs     = deleteDiffs,
				StatusDiffs     = statusDiffs
			};

			updateHandle  = trianglesJob.Schedule(updateHandle);
			updateRunning = true;
		}

		private void CompleteAndRebuildBatches()
		{
			updateHandle.Complete();
			updateRunning = false;

			BuildBatches();
		}

		private void BuildBatches()
		{
			foreach (var triangle in deleteDiffs) HideVisual(triangle);
			deleteDiffs.Clear();

			foreach (var triangle in createDiffs)
			{
				if (triangle.Split == false) ShowVisual(triangle);
			}
			createDiffs.Clear();

			foreach (var triangle in statusDiffs)
			{
				if (triangle.Split == true) HideVisual(triangle);
				else                        ShowVisual(triangle);
			}
			statusDiffs.Clear();
		}

		private void ShowVisual(Triangle triangle)
		{
			var batch = GetBatch(batches);

			batch.AddTriangle(triangle, radius);
			triangleBatches.Add(triangle.Hash, batch);
		}

		private void HideVisual(Triangle triangle)
		{
			if (triangleBatches.Remove(triangle.Hash, out var batch) == true)
			{
				batch.RemoveTriangle(triangle.Hash);

				if (batch.Count == 0)
				{
					batches.Remove(batch);
					Batch.Pool.Push(batch);
				}
			}
		}

		private static Batch GetBatch(List<Batch> batches)
		{
			foreach (var batch in batches)
			{
				if (batch.Count < 128) return batch;
			}

			var newBatch = Batch.Pool.Count > 0 ? Batch.Pool.Pop() : new Batch();
			newBatch.Count = 0;
			batches.Add(newBatch);
			return newBatch;
		}

		private static Matrix4x4 RemoveTranslation(Matrix4x4 matrix)
		{
			matrix.m03 = 0;
			matrix.m13 = 0;
			matrix.m23 = 0;
			return matrix;
		}

		private Matrix4x4 GenerateWaterMatrix(Camera finalCamera, float scale, float degrees)
		{
			return Matrix4x4.Rotate(Quaternion.Euler(0.0f, 0.0f, degrees))
				* Matrix4x4.LookAt(transform.position, finalCamera.transform.position, Vector3.up).inverse
				* Matrix4x4.Scale(Vector3.one / scale);
		}

		private void AdvanceLayer(Camera finalCamera, float scale, float deltaBlend, ref Matrix4x4 matrixA, ref Matrix4x4 matrixB, ref float blend)
		{
			if (blend >= 0.0f)
			{
				blend += deltaBlend;

				if (blend > 1.0f)
				{
					matrixA = matrixB;
					matrixB = GenerateWaterMatrix(finalCamera, scale, UnityEngine.Random.value * 360.0f);
					blend  %= 1.0f;
				}
			}
			else
			{
				matrixA = GenerateWaterMatrix(finalCamera, scale, UnityEngine.Random.value * 360.0f);
				matrixB = GenerateWaterMatrix(finalCamera, scale, UnityEngine.Random.value * 360.0f);
				blend   = 0.0f;
			}
		}

		private void HandlePreDraw(ref Material drawMaterial, MaterialPropertyBlock drawProperties, Bounds bounds, Camera finalCamera)
		{
			if (material == null) return;
			if (fade == true && landscapeOpacity >= 1.0f) return;

			drawMaterial = material;

			var altitude    = CalculateWorldAltitude(finalCamera.transform.position);
			var fadeOpacity = fade == true ? Mathf.InverseLerp(fadeDistance, 0.0f, altitude) : 1.0f;
			var o2w         = RemoveTranslation(transform.localToWorldMatrix);
			var w2o         = RemoveTranslation(transform.worldToLocalMatrix);
			var center      = (double3)(float3)transform.position;
			var delta       = (double3)(float3)finalCamera.transform.position - center;
			var cameraN     = math.normalize(delta);
			var cameraW     = -math.dot(cameraN, center + cameraN * radius);

			drawProperties.SetMatrix(_SGT_OceanToWorld, o2w);
			drawProperties.SetMatrix(_SGT_WorldToOcean, w2o);

			drawProperties.SetFloat(_SGT_OceanContrast, contrast);
			drawProperties.SetFloat(_SGT_OceanSaturation, saturation);
			drawProperties.SetFloat(_SGT_OceanSurfaceSmoothness, currentSurfaceSmoothness);
			drawProperties.SetColor(_SGT_OceanSurfaceColor, surfaceColor);
			drawProperties.SetColor(_SGT_OceanSurfaceScattering, surfaceScattering * surfaceScattering.a);
			drawProperties.SetFloat(_SGT_OceanSurfaceDensity, surfaceDensity);

			drawProperties.SetVector(_SGT_OceanFadeOpacity, new Vector2(fadeOpacity, 1.0f - landscapeOpacity));
			drawProperties.SetFloat(_SGT_OceanFadeDensity, fadeDeepDensity);
			drawProperties.SetFloat(_SGT_OceanUnderwaterDistance, 5.0f / math.max(surfaceDensity, 0.1f));
			drawProperties.SetVector(_SGT_OceanWaveInvAmplitude, new Vector2(1.0f / math.max(wavesAmplitude, 0.001f), Mathf.Clamp01(wavesSteepness * 4.0f)));

			WriteWaves(drawProperties);
			drawProperties.SetTexture(_SGT_OceanNoiseTex, NoiseTex);

			drawProperties.SetMatrix(_SGT_OceanShoreMatrixA, shoreMatrixA);
			drawProperties.SetMatrix(_SGT_OceanShoreMatrixB, shoreMatrixB);
			drawProperties.SetFloat(_SGT_OceanShoreBlend, shoreBlend);

			drawProperties.SetMatrix(_SGT_OceanCausticsMatrixA, causticsMatrixA);
			drawProperties.SetMatrix(_SGT_OceanCausticsMatrixB, causticsMatrixB);
			drawProperties.SetFloat(_SGT_OceanCausticsBlend, causticsBlend);
			drawProperties.SetVector(_SGT_OceanCausticsDirection, GetLightDirection());

			drawProperties.SetVector(_SGT_OceanSphereData, new Vector4((float)center.x, (float)center.y, (float)center.z, radius));
			drawProperties.SetVector(_SGT_OceanPlaneData, new Vector4((float)cameraN.x, (float)cameraN.y, (float)cameraN.z, (float)cameraW));

			if (sky != null)
			{
				sky.ApplyReflectionSettings(drawProperties);
				sky.ApplyGradingSettings(drawProperties);
			}

			if (cloud != null)
			{
				var waves           = CalculateWaves(finalCamera.transform.position);
				var submersionRatio = 0.0f;

				if (waves.HeightAboveWater < 0.0f)
				{
					submersionRatio = Mathf.Clamp01(-waves.HeightAboveWater / math.max(0.001f, underwaterRadius));
				}

				cloud.UnderwaterRatio = submersionRatio;
			}
		}

		protected virtual void LateUpdate()
		{
			UpdatePosition();
			UpdateWaves();

			if (batches.Count > 0)
			{
				if (updateRunning == false) ScheduleUpdate(detail);
				if (updateHandle.IsCompleted == true) CompleteAndRebuildBatches();
			}
			else
			{
				ScheduleUpdate(0.01f);
				CompleteAndRebuildBatches();
			}

			chopPosition     += chopSpeed * Time.deltaTime;
			causticsPosition += causticsSpeed * Time.deltaTime;

			var finalCamera = SgtVolumeCamera.GetPrimaryCamera();

			if (sky != null && finalCamera != null)
			{
				var altitude = CalculateWorldAltitude(finalCamera.transform.position);
				var targetLO = fade == true && altitude >= fadeDistance ? 1.0f : 0.0f;

				landscapeOpacity = (fade == true && landscapeOpacity >= 0.0f)
					? Mathf.MoveTowards(landscapeOpacity, targetLO, Time.deltaTime)
					: targetLO;

				AdvanceLayer(finalCamera, chopScale,     Time.deltaTime * chopSpeed * 0.15f, ref chopMatrixA,     ref chopMatrixB,     ref chopBlend);
				AdvanceLayer(finalCamera, shoreScale,    Time.deltaTime * shoreSpeed,        ref shoreMatrixA,    ref shoreMatrixB,    ref shoreBlend);
				AdvanceLayer(finalCamera, causticsScale, Time.deltaTime,                     ref causticsMatrixA, ref causticsMatrixB, ref causticsBlend);

				currentSurfaceSmoothness = surfaceSmoothness;

				if (cloud != null && surfaceSmoothnessOcclusion > 0.0f)
				{
					var sunDir       = sky.LightDirection.normalized;
					var cloudOpacity = cloud.CalculateApproximateOpacity(finalCamera.transform.position, sunDir, surfaceSmoothnessOcclusion, surfaceSmoothnessLod);

					currentSurfaceSmoothness = Mathf.Lerp(surfaceSmoothness, 0.0f, cloudOpacity);
				}
			}
		}

		public override void CalculateSortDistance(Vector3 worldPoint)
		{
			sortDistance = Vector3.Distance(worldPoint, transform.position);
		}

		public override void RenderOceanBuffer(SgtVolumeManager manager, Camera finalCamera, int frame, Vector2Int renderSize)
		{
			if (blitMaterial == null)
			{
				blitMaterial = CwHelper.CreateTempMaterial("SgtOcean", "Hidden/SgtOcean");
			}

			blitMaterial.SetVector(_SGT_WCam, finalCamera.transform.position);
			blitMaterial.SetVector(_SGT_OceanWaveInvAmplitude, new Vector2(1.0f / math.max(wavesAmplitude, 0.001f), Mathf.Clamp01(wavesSteepness * 4.0f)));
			blitMaterial.EnableKeyword("_SGT_SHAPE_SPHERE");

			SetKeyword(blitMaterial, "_SGT_DISPLACEMENT_ON", wavesAmplitude > 0.0f);
			SetKeyword(blitMaterial, "_SGT_WAVES_1",          wavesQuality == 1);
			SetKeyword(blitMaterial, "_SGT_WAVES_2",          wavesQuality == 2);
			SetKeyword(blitMaterial, "_SGT_WAVES_3",          wavesQuality == 3);

			if (chop == true && chopTexture != null)
			{
				var safeScale    = math.max(chopScale, 0.001f);
				var safeDistance = math.max(chopDistance, safeScale * 2.0f);
				var maxOctave    = math.clamp(math.round(math.log2(safeDistance / (safeScale * 8.0f))), 1.0f, 8.0f);

				blitMaterial.SetTexture(_SGT_ChopTexture, chopTexture);
				blitMaterial.SetMatrix(_SGT_ChopMatrixA, chopMatrixA);
				blitMaterial.SetMatrix(_SGT_ChopMatrixB, chopMatrixB);
				blitMaterial.SetFloat(_SGT_ChopBlend, Mathf.SmoothStep(0.0f, 1.0f, chopBlend));
				blitMaterial.SetVector(_SGT_ChopData, new Vector4(chopStrength, chopPosition, maxOctave, safeDistance));
				blitMaterial.EnableKeyword("_SGT_CHOP_ON");
			}
			else
			{
				blitMaterial.DisableKeyword("_SGT_CHOP_ON");
			}

			if (ripples == true && ripplesStrength > 0.0f)
			{
				blitMaterial.SetFloat(_SGT_RipplesStrength, ripplesStrength);
				blitMaterial.EnableKeyword("_SGT_RIPPLES_ON");
			}
			else
			{
				blitMaterial.DisableKeyword("_SGT_RIPPLES_ON");
			}

			blitMaterial.enableInstancing = true;

			var o2w    = RemoveTranslation(transform.localToWorldMatrix);
			var w2o    = RemoveTranslation(transform.worldToLocalMatrix);
			var rot    = Quaternion.Inverse(transform.rotation) * transform.position;
			var center = transform.position;

			properties.SetMatrix(_SGT_OceanToWorld, o2w);
			properties.SetMatrix(_SGT_WorldToOcean, w2o);
			properties.SetVector(_SGT_OceanOffset, rot);
			properties.SetFloat(_SGT_OceanRadius, radius);
			properties.SetVector(_SGT_OceanSphereData, new Vector4(center.x, center.y, center.z, radius));
			properties.SetVector(_SGT_OceanFadeOpacity, new Vector2(1.0f, landscapeOpacity));

			WriteWaves(properties);

			foreach (var batch in batches)
			{
				properties.SetVectorArray(_SGT_OceanOrigins,    batch.PositionsO);
				properties.SetVectorArray(_SGT_OceanPositionsA, batch.PositionsA);
				properties.SetVectorArray(_SGT_OceanPositionsB, batch.PositionsB);
				properties.SetVectorArray(_SGT_OceanPositionsC, batch.PositionsC);

				SgtVolumeCamera.AddDrawMeshInstancedProcedural(GetMesh(), 0, blitMaterial, 0, batch.Count, properties);
			}
		}

		private static void SetKeyword(Material mat, string keyword, bool enabled)
		{
			if (enabled) mat.EnableKeyword(keyword);
			else         mat.DisableKeyword(keyword);
		}

		private Vector3 GetLightDirection()
		{
			var finalLight = causticsLight;

			if (finalLight == null)
			{
				var lights = SgtLight.Find(-1, transform.position);
				if (lights.Count > 0) finalLight = lights[0];
			}

			if (finalLight != null && finalLight.isActiveAndEnabled == true)
			{
				var isPoint = finalLight.CachedLight.type == LightType.Point || (finalLight.CachedLight.type == LightType.Directional && finalLight.TreatAsPoint == true);
				return isPoint
					? Vector3.Normalize(finalLight.CachedTransform.position - transform.position)
					: finalLight.CachedTransform.forward;
			}

			return Vector3.forward;
		}
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Ocean
{
	[UnityEditor.CanEditMultipleObjects]
	[UnityEditor.CustomEditor(typeof(SgtOcean))]
	public class SgtOcean_Editor : CwEditor
	{
		protected override void OnInspector()
		{
			SgtOcean tgt; SgtOcean[] tgts; GetTargets(out tgt, out tgts);

			var markParentForRebuild = false;

			BeginError(Any(tgts, t => t.Material == null));
				Draw("material", "The material used to render the fluid surface.\n\nNOTE: This must use the <b>SGT/Ocean</b> shader.");
			EndError();
			BeginError(Any(tgts, t => t.Sky == null));
				Draw("sky");
			EndError();
			Draw("radius", "The radius of the ocean.");
			Draw("detail", "The overall detail of the ocean relative to the camera distance. The higher you set this, the more triangles it will have.");
			Draw("fluidDensity", "The density of the fluid used for buoyancy in kg/m^3 (seawater = 1025).");
			Draw("cloud", "If you want cloud shadows to appear on the surface of the ocean, specify them here.");

			Separator();

			Draw("cameraOffset", "This allows you to offset the camera distance in world space when rendering the ocean, giving you fine control over the render order.");
			BeginDisabled();
				var finalCamera = SgtVolumeCamera.GetPrimaryCamera();
				if (finalCamera != null)
				{
					UnityEditor.EditorGUILayout.FloatField("Height Above Water", tgt.CalculateWaves(finalCamera.transform.position).HeightAboveWater);
				}
			EndDisabled();

			Separator();

			Draw("contrast", "The contrast of the ocean color grading.");
			Draw("saturation", "The saturation of the ocean color grading.");

			Separator();

			Draw("surfaceColor", "The color of the fluid when viewed from above the surface.");
			Draw("surfaceScattering", "The color of the sub surface scattering.");
			Draw("surfaceDensity", "The density of the water when viewed from above the surface.");
			Draw("surfaceSmoothness", "The PBR smoothness of the surface material.");
			BeginIndent();
				Draw("surfaceSmoothnessOcclusion", "This allows you to control how much the smoothness value can be reduced by clouds in the way.", "Occlusion");
				Draw("surfaceSmoothnessLod", "This allows you to control the LOD used by <b>SurfaceSmoothnessOcclusion</b>.", "LOD");
			EndIndent();

			Separator();

			Draw("underwaterRadius", "The inner radius threshold below which the camera is fully submerged underwater.");
			Draw("underwaterShadowRange", "The distance from the camera the cloud shadow calculations will use. This should approximately be the underwater fog distance (4.6 * density).");

			Separator();

			Draw("wavesAmplitude", "How high the waves can reach in meters.");
			Draw("wavesSteepness", "How choppy the waves are.");
			Draw("wavesSpeed", "How fast the waves animate.");
			Draw("wavesQuality", "The amount of combined wave layers.");

			Separator();

			Draw("windDirection", "The direction of the wind in world space.");
			Draw("windSpeed", "The speed of the wind in world space.");

			Separator();

			Draw("shoreScale", "The size of the shore texture in world space.");
			Draw("shoreSpeed", "The animation speed of the shore.");

			Separator();

			Draw("chop", "Apply fine FFT surface detail to the ocean?");
			if (Any(tgts, t => t.Chop == true))
			{
				BeginIndent();
					BeginError(Any(tgts, t => t.ChopTexture == null));
						Draw("chopTexture", "The 3D FFT wave texture for surface chop.\n\nRG = Slope\nB = Crest Curvature\nA = Foam", "Texture");
					EndError();
					Draw("chopScale", "The base size of the smallest chop octave in world space.", "Scale");
					Draw("chopDistance", "The maximum distance in world space where chop detail remains visible.", "Distance");
					Draw("chopSpeed", "The animation speed of the chop detail.", "Speed");
					Draw("chopStrength", "The chop detail strength will be multiplied by this.", "Strength");
				EndIndent();
			}

			Separator();

			Draw("ripples", "Apply rain ripples to the ocean surface?");
			if (Any(tgts, t => t.Ripples == true))
			{
				BeginIndent();
					Draw("ripplesStrength", "The ripples texture strength will be multiplied by this.", "Strength");
				EndIndent();
			}

			Separator();

			Draw("fade", "Ocean rendering can look bad at extreme distances, so fade it out.\n\nNOTE: If you enable this, your landscape should use the <b>OceanFade</b> setting.");
			if (Any(tgts, t => t.Fade == true))
			{
				BeginIndent();
					Draw("fadeDistance", "The ocean will completely disappear at this distance in world space.");
					Draw("fadeDeepDistance", "The deep ocean surface effect will be fully revealed at this distance in world space.", "Deep Distance");
					Draw("fadeDeepDensity", ref markParentForRebuild, "The deep ocean surface effect will have this density.", "Deep Density");
				EndIndent();
			}

			Separator();

			Draw("causticsLight", "The light source for the caustics.");
			Draw("causticsScale", "The size of the caustics texture in world space.");
			Draw("causticsSpeed", "The animation speed of the caustics.");

			if (markParentForRebuild == true)
			{
				foreach (var landscape in SgtLandscape.AllLandscapes)
				{
					if (landscape is SgtSphereLandscape sphereLandscape && sphereLandscape.OceanFade != null && System.Array.IndexOf(tgts, sphereLandscape.OceanFade) >= 0)
					{
						sphereLandscape.MarkForRebuild();
					}
				}
			}

			Separator();

			if (Button("Randomize Hue") == true)
			{
				Each(tgts, t => t.RandomizeHue(), true, true);
			}
		}

		[UnityEditor.MenuItem("GameObject/CW/Space Graphics Toolkit/Ocean", false, 10)]
		public static void CreateMenuItem()
		{
			var parent   = CwHelper.GetSelectedParent();
			var instance = SgtOcean.Create(parent != null ? parent.gameObject.layer : 0, parent);

			CwHelper.SelectAndPing(instance);
		}
	}
}
#endif
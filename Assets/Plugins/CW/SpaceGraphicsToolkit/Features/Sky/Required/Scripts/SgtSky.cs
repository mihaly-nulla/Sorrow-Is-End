using UnityEngine;
using CW.Common;
using SpaceGraphicsToolkit.LightAndShadow;
using SpaceGraphicsToolkit.Volumetrics;
using Unity.Jobs;
using UnityEngine.Jobs;
using Unity.Collections;
using Unity.Mathematics;
using Unity.Burst;
using System.Collections.Generic;

namespace SpaceGraphicsToolkit.Sky
{
	/// <summary>This component allows you to draw a volumetric atmosphere around a planet.</summary>
	[ExecuteInEditMode]
	[AddComponentMenu("Space Graphics Toolkit/SGT Sky")]
	public partial class SgtSky : MonoBehaviour, SgtLightOccluder.IOccluder
	{
		/// <summary>The material used to render this component.
		/// NOTE: This material must use the <b>Space Graphics Toolkit/Atmosphere</b> shader. You cannot use a normal shader.</summary>
		public Material Material { set { if (material != value) { material = value; } } get { return material; } } [SerializeField] private Material material;

		/// <summary>The color tint of the sky.</summary>
		public Color Color { set { color = value; } get { return color; } } [SerializeField] private Color color = Color.white;

		/// <summary>The <b>Color.rgb</b> values will be multiplied by this.</summary>
		public float Brightness { set { brightness = value; } get { return brightness; } } [SerializeField] private float brightness = 1.0f;

		/// <summary>The contrast of the sky color grading.</summary>
		public float Contrast { set { contrast = value; } get { return contrast; } } [SerializeField] [Range(0.0f, 3.0f)] private float contrast = 1.0f;

		/// <summary>The saturation of the sky color grading.</summary>
		public float Saturation { set { saturation = value; } get { return saturation; } } [SerializeField] [Range(0.0f, 3.0f)] private float saturation = 1.0f;

		/// <summary>If you use the <b>SgtSkyLighter</b> to apply ambient like to the dark side of the planet surface, this allows you to tint it.</summary>
		public Color AmbientTint { set { ambientTint = value; } get { return ambientTint; } } [SerializeField] private Color ambientTint = new Color(1.0f, 1.0f, 1.0f, 0.15f);

		/// <summary>The radius of the meshes set in the SgtSharedMaterial.</summary>
		public float InnerMeshRadius { set { innerMeshRadius = value; } get { return innerMeshRadius; } } [SerializeField] private float innerMeshRadius = 100.0f;

		/// <summary>When <b>SolidCore</b> is enabled, the inner occlusion sphere will stay at least this far below the camera.</summary>
		public float SolidCoreOffset { set { solidCoreOffset = value; } get { return solidCoreOffset; } } [SerializeField] private float solidCoreOffset = 5.0f;

		/// <summary>This allows you to set how high the atmosphere extends above the surface of the planet in local space.</summary>
		public float Height { set { height = value; } get { return height; } } [SerializeField] private float height = 10.0f;

		/// <summary>This allows you to adjust the fog level of the atmosphere.</summary>
		public float Density { set { density = value; } get { return density; } } [SerializeField] private float density = 1.0f;

		/// <summary>This allows you to bias the fog downward, so it's stronger on the terrain, and applies less to clouds.</summary>
		public float Weight { set { weight = value; } get { return weight; } } [SerializeField] private float weight = 1.0f;

		/// <summary>This allows you to offset the camera distance in world space when rendering the atmosphere, giving you fine control over the render order.</summary>
		public float CameraOffset { set { cameraOffset = value; } get { return cameraOffset; } } [SerializeField] private float cameraOffset = 0.1f;

		/// <summary>This allows you to control how easy it is to see the stars and other objects outside the atmosphere when it's dark.</summary>
		public float RevealStars { set { revealStars = value; } get { return revealStars; } } [SerializeField] [Range(0.0f, 1.0f)] private float revealStars = 1.0f;

		/// <summary>This allows you to control how fast the opacity of the sky increases as the camera descends.</summary>
		public float DepthOpaque { set { depthOpaque = value; } get { return depthOpaque; } } [SerializeField] private float depthOpaque = 50.0f;

		/// <summary>The Rayleigh scattering color.</summary>
		public Color RayleighColor { set { if (rayleighColor != value) { rayleighColor = value; lutDirty = true; } } get { return rayleighColor; } } [SerializeField] private Color rayleighColor = new Color(0.17522f, 0.4078f, 1.0f);

		/// <summary>The Rayleigh scattering color is multiplied by this.</summary>
		public float RayleighMultiplier { set { if (rayleighMultiplier != value) { rayleighMultiplier = value; lutDirty = true; } } get { return rayleighMultiplier; } } [SerializeField] private float rayleighMultiplier = 33.1f;

		/// <summary>The 0..1 altitude where Rayleigh scattering dominates.</summary>
		public float RayleighHeight { set { if (rayleighHeight != value) { rayleighHeight = value; lutDirty = true; } } get { return rayleighHeight; } } [SerializeField] [Range(0.001f, 1.0f)] private float rayleighHeight = 0.5f;

		/// <summary>The Mie absorption.</summary>
		public float MieAbsorb { set { if (mieAbsorb != value) { mieAbsorb = value; lutDirty = true; } } get { return mieAbsorb; } } [SerializeField] private float mieAbsorb = 4.4f;

		/// <summary>The Mie scattering color is multiplied by this.</summary>
		public float MieMultiplier { set { if (mieMultiplier != value) { mieMultiplier = value; lutDirty = true; } } get { return mieMultiplier; } } [SerializeField] private float mieMultiplier = 21.0f;

		/// <summary>The 0..1 altitude where Mie scattering dominates.</summary>
		public float MieHeight { set { if (mieHeight != value) { mieHeight = value; lutDirty = true; } } get { return mieHeight; } } [SerializeField] [Range(0.001f, 1.0f)] private float mieHeight = 0.08f;

		/// <summary>The Mie scattering asymmetry factor.</summary>
		public float MieAsymmetry { set { if (mieAsymmetry != value) { mieAsymmetry = value; lutDirty = true; } } get { return mieAsymmetry; } } [SerializeField] [Range(0.0f, 0.95f)] private float mieAsymmetry = 0.8f;

		/// <summary>The secondary Mie scattering asymmetry factor for the sun.</summary>
		public float MieAsymmetry2 { set { mieAsymmetry2 = value; } get { return mieAsymmetry2; } } [SerializeField] [Range(0.0f, 0.9995f)] private float mieAsymmetry2 = 0.999f;

		/// <summary>The ozone absorption color.</summary>
		public Color OzoneColor { set { if (ozoneColor != value) { ozoneColor = value; lutDirty = true; } } get { return ozoneColor; } } [SerializeField] private Color ozoneColor = new Color(0.345f, 1.0f, 0.045f);

		/// <summary>The ozone absorption color is multiplied by this.</summary>
		public float OzoneMultiplier { set { if (ozoneMultiplier != value) { ozoneMultiplier = value; lutDirty = true; } } get { return ozoneMultiplier; } } [SerializeField] private float ozoneMultiplier = 1.881f;

		/// <summary>The 0..1 altitude where ozone absorption dominates.</summary>
		public float OzoneHeight { set { ozoneHeight = value; } get { return ozoneHeight; } } [SerializeField] [Range(0.0f, 1.0f)] private float ozoneHeight = 0.25f;

		/// <summary>The 0..1 thickness ozone absorption dominates.</summary>
		public float OzoneThickness { set { ozoneThickness = value; } get { return ozoneThickness; } } [SerializeField] [Range(0.0f, 1.0f)] private float ozoneThickness = 0.15f;

		/// <summary>The albedo texture applied to the sky.
		/// NOTE: This requires <b>Material</b> to have the <b>ALBEDO</b> setting enabled.</summary>
		public Texture AlbedoTex { set { albedoTex = value; } get { return albedoTex; } } [SerializeField] private Texture albedoTex;

		/// <summary>The brightness applied before tone mapping.</summary>
		public float Exposure { set { exposure = value; } get { return exposure; } } [SerializeField] private float exposure = 20.0f;

		/// <summary>The emission color of the sky.</summary>
		public Color EmissionColor { set { emissionColor = value; } get { return emissionColor; } } [SerializeField] private Color emissionColor = Color.white;

		/// <summary>The <b>EmissionColor.rgb</b> values will be multiplied by this.</summary>
		public float EmissionBrightness { set { emissionBrightness = value; } get { return emissionBrightness; } } [SerializeField] private float emissionBrightness = 0.0f;

		/// <summary>Equirectangular mask texture for snow. White = snow down to sea level, Black = snow only above SnowHeight.</summary>
		public Texture SnowMask { set { snowMask = value; } get { return snowMask; } } [SerializeField] private Texture snowMask;

		/// <summary>Invert the SnowMask data?</summary>
		public bool SnowInvert { set { snowInvert = value; } get { return snowInvert; } } [SerializeField] private bool snowInvert;

		/// <summary>Offset the SnowMask latitude toward or away from the poles.</summary>
		public float SnowShift { set { snowShift = value; } get { return snowShift; } } [SerializeField] [Range(-1.0f, 1.0f)] private float snowShift;

		/// <summary>The base tint color of the snow.</summary>
		public Color SnowColor { set { snowColor = value; } get { return snowColor; } } [SerializeField] private Color snowColor = new Color(0.96f, 0.97f, 1.0f);

		/// <summary>The height above sea level where snow begins in unmasked (black) regions.</summary>
		public float SnowHeight { set { snowHeight = value; } get { return snowHeight; } } [SerializeField] private float snowHeight = 500.0f;

		/// <summary>The height range over which bare ground transitions into snow.</summary>
		public float SnowFalloff { set { snowFalloff = value; } get { return snowFalloff; } } [SerializeField] private float snowFalloff = 100.0f;

		/// <summary>All activate and enabled SgtSky instances in the scene.</summary>
		public static LinkedList<SgtSky> Instances = new LinkedList<SgtSky>();

		public delegate void PreDrawEventHandler(ref Material drawMaterial, MaterialPropertyBlock drawProperties, Bounds bounds, Camera finalCamera);
		public event PreDrawEventHandler OnPreDraw;

		[System.NonSerialized] private LinkedListNode<SgtSky> node;

		public Vector3 LightDirection { get { return lightDirection; } }
		public Color LightColor { get { return lightColor; } }
		public float LightIntensity { get { return lightIntensity; } }
		public float MainCameraBrightness { get { return mainCameraBrightness; } }
		
		private static JobHandle radianceQueue;
		private static Mesh      sphereMesh;
		private static bool      sphereMeshCreated;

		[System.NonSerialized] Matrix4x4 drawMatrix;
		[System.NonSerialized] Vector3   lossyScale;

		private static float sphereInflate = 1.02f;

		[System.NonSerialized] private Material blitMaterial;
		[System.NonSerialized] private MaterialPropertyBlock properties;
		[System.NonSerialized] private Texture2D transmittanceLut;
		[System.NonSerialized] private Texture3D radianceLut;
		[System.NonSerialized] private Texture2D lightingLut;
		[System.NonSerialized] private Vector3 lightDirection;
		[System.NonSerialized] private Color lightColor;
		[System.NonSerialized] private float lightIntensity;
		[System.NonSerialized] private int jobStage;
		[System.NonSerialized] private JobHandle jobHandle;
		[System.NonSerialized] private bool jobRunning;
		[System.NonSerialized] private bool lutDirty = true;
		[System.NonSerialized] private float mainCameraBrightness;

		private static readonly int _SGT_HasVolumetricClouds  = Shader.PropertyToID("_SGT_HasVolumetricClouds");
		private static readonly int _SGT_WorldToSky           = Shader.PropertyToID("_SGT_WorldToSky");
		private static readonly int _SGT_SkyToWorld           = Shader.PropertyToID("_SGT_SkyToWorld");
		private static readonly int _SGT_SkyColor             = Shader.PropertyToID("_SGT_SkyColor");
		private static readonly int _SGT_SkyBrightness        = Shader.PropertyToID("_SGT_SkyBrightness");
		private static readonly int _SGT_SkyContrast          = Shader.PropertyToID("_SGT_SkyContrast");
		private static readonly int _SGT_SkySaturation        = Shader.PropertyToID("_SGT_SkySaturation");
		private static readonly int _SGT_SkyAmbientTint       = Shader.PropertyToID("_SGT_SkyAmbientTint");
		private static readonly int _SGT_SkyAltitudeData      = Shader.PropertyToID("_SGT_SkyAltitudeData");
		private static readonly int _SGT_SkyRadius            = Shader.PropertyToID("_SGT_SkyRadius");
		private static readonly int _SGT_SkyDensity           = Shader.PropertyToID("_SGT_SkyDensity");
		private static readonly int _SGT_SkyRadianceTex       = Shader.PropertyToID("_SGT_SkyRadianceTex");
		private static readonly int _SGT_SkyRadianceLod       = Shader.PropertyToID("_SGT_SkyRadianceLod");
		private static readonly int _SGT_SkyMieWeight         = Shader.PropertyToID("_SGT_SkyMieWeight");
		private static readonly int _SGT_SkyMieData           = Shader.PropertyToID("_SGT_SkyMieData");
		private static readonly int _SGT_SkyExposure          = Shader.PropertyToID("_SGT_SkyExposure");
		private static readonly int _SGT_SkyDepthOpaque       = Shader.PropertyToID("_SGT_SkyDepthOpaque");
		private static readonly int _SGT_SkyRevealStars       = Shader.PropertyToID("_SGT_SkyRevealStars");
		private static readonly int _SGT_SkyLightingTex       = Shader.PropertyToID("_SGT_SkyLightingTex");
		private static readonly int _SGT_SkyAlbedoTex         = Shader.PropertyToID("_SGT_SkyAlbedoTex");
		private static readonly int _SGT_SkyEmissionColor     = Shader.PropertyToID("_SGT_SkyEmissionColor");
		private static readonly int _SGT_CachedLightDirection = Shader.PropertyToID("_SGT_CachedLightDirection");
		private static readonly int _SGT_CachedLightColor     = Shader.PropertyToID("_SGT_CachedLightColor");
		private static readonly int _SGT_ObjectToWorld        = Shader.PropertyToID("_SGT_ObjectToWorld");
		private static readonly int _SGT_WorldToObject        = Shader.PropertyToID("_SGT_WorldToObject");
		private static readonly int _SGT_CloudDensity         = Shader.PropertyToID("_SGT_CloudDensity");

		private static readonly int _SGT_LandscapeSnowColor = Shader.PropertyToID("_SGT_LandscapeSnowColor");

		public int CalculateSnowHash()
		{
			var hash = 17;
			hash = hash * 31 + innerMeshRadius.GetHashCode();
			hash = hash * 31 + (snowMask != null ? snowMask.GetHashCode() : 0);
			hash = hash * 31 + snowInvert.GetHashCode();
			hash = hash * 31 + snowShift.GetHashCode();
			hash = hash * 31 + snowHeight.GetHashCode();
			hash = hash * 31 + snowFalloff.GetHashCode();
			return hash;
		}

		public void ApplyLandscapeSnowColor(MaterialPropertyBlock properties)
		{
			properties.SetColor(_SGT_LandscapeSnowColor, snowColor);
		}

		public static void ClearLandscapeSnowColor(MaterialPropertyBlock properties)
		{
			properties.SetColor(_SGT_LandscapeSnowColor, new Color(0.96f, 0.97f, 1.0f));
		}

		private struct ParticleData
		{
			public double Height;
			public double3 Color;
			public double Absorb;
			public double Thickness;
		}

		public float OuterRadius { get { return innerMeshRadius + height; } }
		public float3 MieWeight { get { return math.pow(new float3(680.0f, 550.0f, 440.0f) / 550.0f, 4.0f - mieAsymmetry); } }

		public static Mesh SphereMesh
		{
			get
			{
				if (sphereMeshCreated == false)
				{
					var go = GameObject.CreatePrimitive(PrimitiveType.Sphere);

					sphereMesh        = go.GetComponent<MeshFilter>().sharedMesh;
					sphereMeshCreated = true;

					DestroyImmediate(go);
				}
				return sphereMesh;
			}
		}

		public Material BlitMaterial { get { return blitMaterial; } }
		public Texture3D RadianceLut { get { return radianceLut; } }
		public Texture2D LightingLut { get { return lightingLut; } }

		public void MarkLutDirty() { lutDirty = true; }

		private static float FastAsin(float x)
		{
			return x + (x * x * x / 6.0f) + ((3.0f * x * x * x * x * x) / 40.0f);
		}

		public float SampleSnowMask(Vector3 worldPos)
		{
			var mask = 0.0f;

			if (snowMask is Texture2D snowTex2D && snowTex2D.isReadable == true)
			{
				var localPos = transform.InverseTransformPoint(worldPos).normalized;
				var u        = Mathf.Atan2(localPos.z, localPos.x) / (2.0f * Mathf.PI) + 0.5f;
				var v        = Mathf.Clamp01(FastAsin(Mathf.Clamp(localPos.y, -1.0f, 1.0f)) / Mathf.PI + 0.5f + Mathf.Sign(localPos.y) * snowShift);

				mask = snowTex2D.GetPixelBilinear(u, v).r;
			}

			return snowInvert == true ? 1.0f - mask : mask;
		}

		public void RandomizeRayleighHue()
		{
			Color.RGBToHSV(rayleighColor, out var h, out var s, out var v);
			rayleighColor = Color.HSVToRGB(UnityEngine.Random.value, s, v);
			MarkLutDirty();
		}

		public static SgtSky Create(int layer = 0, Transform parent = null)
		{
			return Create(layer, parent, Vector3.zero, Quaternion.identity, Vector3.one);
		}

		public static SgtSky Create(int layer, Transform parent, Vector3 localPosition, Quaternion localRotation, Vector3 localScale)
		{
			return CwHelper.CreateGameObject("Sky", layer, parent, localPosition, localRotation, localScale).AddComponent<SgtSky>();
		}

		public float GetWorldDensity(Vector3 worldPosition) { return GetLocalDensity(transform.InverseTransformPoint(worldPosition)); }
		public float GetLocalDensity(Vector3 opos) { return 0.0f; }

		float SGT_GetPitch01(float3 rayDir, float3 up, float eyeHeight)
		{
			float power = 2.0f;
			float horizonAngleFromDown = -math.acos(math.clamp(innerMeshRadius / math.max(eyeHeight, 0.00001f), -1.0f, 1.0f));
			float rayAng = math.asin(math.clamp(math.dot(up, rayDir), -1.0f, 1.0f));

			if (rayAng < horizonAngleFromDown)
			{
				float sun01 = math.unlerp(-3.141592653f * 0.5f, horizonAngleFromDown, rayAng);
				return (1.0f - math.pow(1.0f - sun01, 1.0f / power)) * 0.5f;
			}
			else
			{
				float sun01 = math.unlerp(horizonAngleFromDown, 3.141592653f * 0.5f, rayAng);
				return math.pow(sun01, 1.0f / power) * 0.5f + 0.5f;
			}
		}

		float3 GetLutCoord(float3 rayPos, float3 rayDir, float3 sunDir, float dither)
		{
			float3 up         = math.normalize(rayPos);
			float  eyeHeight  = math.length(rayPos);
			float  altitude01 = math.saturate(math.unlerp(innerMeshRadius, innerMeshRadius + height, eyeHeight));
			float  pitch01    = SGT_GetPitch01(rayDir, up, eyeHeight) + (dither - 0.5f) / 128.0f;
			float  sun01      = SGT_GetPitch01(sunDir, up, eyeHeight) + (dither - 0.5f) / 64.0f;

			return new float3(pitch01, altitude01, sun01);
		}

		public Color GetSkyColor(Vector3 rayPos, Vector3 rayDir, Vector3 sunDir)
		{
			rayPos = transform.InverseTransformPoint(rayPos);
			rayDir = transform.InverseTransformDirection(rayDir).normalized;
			sunDir = transform.InverseTransformDirection(sunDir).normalized;

			var coord  = GetLutCoord(rayPos, rayDir, sunDir, 0.5f);
			var ray    = (float4)(Vector4)radianceLut.GetPixelBilinear(coord.x, coord.y, coord.z, jobStage);
			var mie    = math.normalize(ray.xyz * MieWeight + 1e-6f) * ray.w;
			var g      = new float2(mieAsymmetry, mieAsymmetry2);
			var c      = math.dot(rayDir, sunDir);
			var phaseR = 3.0f / (16.0f * 3.141592653f) * (1.0f + c * c);
			var phaseM = 3.0f / (8.0f * 3.141592653f) * ((1.0f - g * g) * (c * c + 1.0f)) / (math.pow(math.abs(1.0f + g * g - 2.0f * c * g), 1.5f) * (2.0f + g * g));
			var final  = 1.0f - math.exp(-(ray.xyz * phaseR + mie * math.dot(phaseM, 1)) * exposure);

			return new Color(final.x, final.y, final.z, 1.0f) * color * brightness;
		}

		public Color GetSkyColorPhaseless(Vector3 rayPos, Vector3 rayDir, Vector3 sunDir)
		{
			rayPos = transform.InverseTransformPoint(rayPos);
			rayDir = transform.InverseTransformDirection(rayDir).normalized;
			sunDir = transform.InverseTransformDirection(sunDir).normalized;

			var coord = GetLutCoord(rayPos, rayDir, sunDir, 0.5f);
			var ray   = (float4)(Vector4)radianceLut.GetPixelBilinear(coord.x, coord.y, coord.z, jobStage);
			var mie   = math.normalize(ray.xyz * MieWeight + 1e-6f) * ray.w;
			var final = 1.0f - math.exp(-(ray.xyz + mie) * exposure);

			return new Color(final.x, final.y, final.z, 1.0f) * color * brightness;
		}

		public Color GetSkyTransmittanceRaw(Vector3 rayPos, Vector3 sunDir)
		{
			rayPos = transform.InverseTransformPoint(rayPos);
			sunDir = transform.InverseTransformDirection(sunDir).normalized;

			float3 up         = math.normalize(rayPos);
			float  eyeHeight  = math.length(rayPos);
			float  altitude01 = math.saturate(math.unlerp(innerMeshRadius, innerMeshRadius + height, eyeHeight));
			float  sun01      = 0.5f + 0.5f * math.dot(sunDir, up);

			return lightingLut.GetPixelBilinear(sun01, altitude01, 0);
		}

		/// <summary>This will return a modified transmittance color, more closely matching perceptual color.</summary>
		public Color GetSkyTransmittance(Vector3 rayPos, Vector3 sunDir)
		{
			rayPos = transform.InverseTransformPoint(rayPos);
			sunDir = transform.InverseTransformDirection(sunDir).normalized;

			var up          = math.normalize((float3)rayPos);
			var sunHeight01 = math.saturate(math.dot(sunDir, up));
			var altitude01  = math.saturate(math.unlerp(innerMeshRadius, innerMeshRadius + height, math.length(rayPos)));
			var sun01       = 0.5f + 0.5f * math.pow(sunHeight01, 0.5f);

			var rawTransmittance = lightingLut.GetPixelBilinear(sun01, altitude01, 0);
			var maxTransmittance = math.max(rawTransmittance.r, math.max(rawTransmittance.g, rawTransmittance.b));
			var tgtTransmittance = new Color(maxTransmittance, maxTransmittance, maxTransmittance);

			return Color.Lerp(rawTransmittance, tgtTransmittance, sunHeight01 * 0.8f);
		}

		public Color GetSkyAmbient(Vector3 worldPos, Vector3 worldSunDir)
		{
			var zenithColor = GetSkyColorPhaseless(worldPos, Vector3.Normalize(worldPos - transform.position), worldSunDir);
			zenithColor.r *= 0.25f;
			zenithColor.g *= 0.25f;
			zenithColor.b *= 0.25f;
			return zenithColor;
		}

		public float CalculateOcclusion(int layers, Vector3 worldEye, Vector3 worldTgt)
		{
			var localEye = transform.InverseTransformPoint(worldEye);
			var localDir = transform.InverseTransformPoint(worldTgt) - localEye;

			var a = Vector3.Dot(localDir, localDir);
			var b = 2.0f * Vector3.Dot(localEye, localDir);
			var c = Vector3.Dot(localEye, localEye) - OuterRadius * OuterRadius;
			var d = b * b - 4.0f * a * c;

			if (d < 0f) return 0.0f;

			var sd   = Mathf.Sqrt(d);
			var t0   = (-b - sd) / (2.0f * a);
			var t1   = (-b + sd) / (2.0f * a);
			var near = Mathf.Max(0.0f, Mathf.Min(t0, t1));
			var far  = Mathf.Max(0.0f, Mathf.Max(t0, t1));

			return far <= near ? 0.0f : GetLocalDensity(localEye + localDir * ((near + far) * 0.5f));
		}

		/// <summary>This will tell you the +- altitude of the input worldPoint relative to the inner mesh radius.</summary>
		public float CalculateWorldAltitude(Vector3 worldPoint)
		{
			var localPoint   = transform.InverseTransformPoint(worldPoint);
			var worldSurface = transform.TransformPoint(localPoint.normalized * innerMeshRadius);
			return Vector3.Distance(worldPoint, worldSurface) * Mathf.Sign(localPoint.magnitude - innerMeshRadius);
		}

		public void ApplyGradingSettings(MaterialPropertyBlock properties)
		{
			properties.SetFloat(_SGT_SkyContrast, contrast);
			properties.SetFloat(_SGT_SkySaturation, saturation);
		}

		/// <summary>Call this to send minimum atmosphere settings to the GPU for ocean reflections.</summary>
		public void ApplyReflectionSettings(MaterialPropertyBlock properties)
		{
			var worldToSky  = Matrix4x4.Scale(Vector3.one * 2.0f * sphereInflate) * drawMatrix.inverse;
			float planetRatio = innerMeshRadius / (innerMeshRadius + height);

			properties.SetMatrix(_SGT_WorldToSky, worldToSky);
			properties.SetColor(_SGT_SkyColor, color);
			properties.SetFloat(_SGT_SkyBrightness, brightness);
			properties.SetColor(_SGT_SkyAmbientTint, ambientTint * ambientTint.a);
			properties.SetVector(_SGT_SkyAltitudeData, new Vector4(1.0f / rayleighHeight, 1.0f / mieHeight, (innerMeshRadius + height) / height, 0.0f));
			properties.SetVector(_SGT_SkyRadius, new Vector4(innerMeshRadius, innerMeshRadius + height, planetRatio, planetRatio));
			properties.SetFloat(_SGT_SkyDensity, density);
			properties.SetFloat(_SGT_SkyExposure, exposure);
			properties.SetVector(_SGT_SkyMieWeight, (Vector3)MieWeight);
			properties.SetVector(_SGT_SkyMieData, new Vector4(mieAsymmetry, mieAsymmetry2, 0.0f, 0.0f));

			if (radianceLut != null) properties.SetTexture("_SGT_SkyRadianceTex", radianceLut);
			if (lightingLut != null) properties.SetTexture("_SGT_SkyLightingTex", lightingLut);

			properties.SetVector(_SGT_CachedLightDirection, lightDirection);
			properties.SetVector(_SGT_CachedLightColor, Color.white);
		}

		public void ApplySettings(MaterialPropertyBlock properties, Camera finalCamera)
		{
			var worldToSky = Matrix4x4.Scale(Vector3.one * 2.0f * sphereInflate) * drawMatrix.inverse;

			properties.SetFloat(_SGT_HasVolumetricClouds, 0.0f);
			properties.SetFloat(_SGT_CloudDensity, 0.0f);
			properties.SetMatrix(_SGT_WorldToSky, worldToSky);
			properties.SetMatrix(_SGT_SkyToWorld, worldToSky.inverse);
			properties.SetColor(_SGT_SkyColor, color);
			properties.SetFloat(_SGT_SkyBrightness, brightness);
			properties.SetFloat(_SGT_SkyContrast, contrast);
			properties.SetFloat(_SGT_SkySaturation, saturation);
			properties.SetColor(_SGT_SkyAmbientTint, ambientTint * ambientTint.a);
			properties.SetVector(_SGT_SkyAltitudeData, new Vector4(1.0f / rayleighHeight, 1.0f / mieHeight, (innerMeshRadius + height) / height, weight));

			if (radianceLut != null)
			{
				properties.SetTexture(_SGT_SkyRadianceTex, radianceLut);
				properties.SetFloat(_SGT_SkyRadianceLod, jobStage);
			}

			if (lightingLut != null) properties.SetTexture(_SGT_SkyLightingTex, lightingLut);

			var planetRadius   = innerMeshRadius / (double)(innerMeshRadius + height);
			var adjustedRadius = math.min(innerMeshRadius, innerMeshRadius + CalculateWorldAltitude(finalCamera.transform.position) - solidCoreOffset);
			var clippedRadius  = adjustedRadius / (double)(innerMeshRadius + height);

			properties.SetVector(_SGT_SkyRadius, new Vector4(innerMeshRadius, innerMeshRadius + height, (float)planetRadius, (float)clippedRadius));
			properties.SetFloat(_SGT_SkyDepthOpaque, depthOpaque);
			properties.SetFloat(_SGT_SkyRevealStars, revealStars);
			properties.SetFloat(_SGT_SkyDensity, density);
			properties.SetFloat(_SGT_SkyExposure, exposure);
			properties.SetColor(_SGT_SkyEmissionColor, emissionColor * emissionBrightness);

			if (albedoTex != null) properties.SetTexture(_SGT_SkyAlbedoTex, albedoTex);

			properties.SetVector(_SGT_SkyMieWeight, (Vector3)MieWeight);
			properties.SetVector(_SGT_SkyMieData, new Vector4(mieAsymmetry, mieAsymmetry2, 0.0f, 0.0f));

			var mask   = 1 << gameObject.layer;
			var lights = SgtLight.Find(mask, transform.position);

			CwHelper.SetTempMaterial(properties);

			SgtShadow.Find(true, mask, lights);
			SgtShadow.FilterOutSphere(transform.position);
			SgtShadow.WriteSphere(SgtShadow.MAX_SPHERE_SHADOWS);
			SgtShadow.WriteRing(SgtShadow.MAX_RING_SHADOWS);

			SgtLight.FilterOut(transform.position);
			SgtSkyLighter.TempDisableAll();
			SgtLight.Write(transform.position, CwHelper.UniformScale(lossyScale) * InnerMeshRadius, null, null, SgtLight.MAX_LIGHTS);
			SgtSkyLighter.TempEnableAll();

			if (lights.Count > 0)
			{
				var position = default(Vector3);
				SgtLight.Calculate(lights[0], Vector3.zero, innerMeshRadius, null, null, ref position, ref lightDirection, ref lightColor, ref lightIntensity);
			}
		}

		public void UpdateSkyLut()
		{
			if (jobRunning == true)
			{
				if (jobHandle.IsCompleted == true) CompleteAndApply();
				else return;
			}

			var lutSize = new int3(128, 32, 64);

			if (transmittanceLut == null)
			{
				transmittanceLut = new Texture2D(256, 128, TextureFormat.RGBAFloat, false) { wrapMode = TextureWrapMode.Clamp };
				lutDirty = true;
			}

			if (lightingLut == null)
			{
				lightingLut = new Texture2D(transmittanceLut.width, transmittanceLut.height, TextureFormat.RGBAFloat, false) { wrapMode = TextureWrapMode.Clamp };
				lutDirty = true;
			}

			if (radianceLut == null)
			{
				radianceLut = new Texture3D(lutSize.x, lutSize.y, lutSize.z, TextureFormat.RGBAFloat, 4) { wrapMode = TextureWrapMode.Clamp };
				lutDirty = true;
			}

			if (lutDirty == true)
			{
				jobStage  = 4;
				jobHandle = default(JobHandle);
				lutDirty  = false;

				ScheduleTransmittanceAndLighting(8);
				ScheduleRadiance(jobStage - 1, 8);
				CompleteAndApply();
			}

			if (jobStage > 0)
			{
				jobHandle = radianceQueue;
				ScheduleRadiance(jobStage - 1, GetRadianceBatches());
				radianceQueue = jobHandle;
			}
		}

		private static int GetRadianceBatches()
		{
			return math.clamp(Unity.Jobs.LowLevel.Unsafe.JobsUtility.JobWorkerCount / 2, 1, 4);
		}

		private void CompleteAndApply()
		{
			jobHandle.Complete();
			jobRunning = false;
			jobStage -= 1;

			if (jobStage == 3) lightingLut.Apply(false);
			radianceLut.Apply(false);
		}

		private static int3 GetMipSize(int3 baseSize, int mipIndex)
		{
			return new int3(math.max(1, baseSize.x >> mipIndex), math.max(1, baseSize.y >> mipIndex), math.max(1, baseSize.z >> mipIndex));
		}

		protected virtual void OnEnable()
		{
			node = Instances.AddLast(this);
			if (properties == null) properties = new MaterialPropertyBlock();
			SgtLightOccluder.Register(this);

			UnityEngine.Rendering.RenderPipelineManager.beginCameraRendering += HandleCameraPreRender;
			Camera.onPreCull += HandleCameraPreRenderBiRP;
		}

		protected virtual void OnDisable()
		{
			SgtLightOccluder.Unregister(this);
			if (jobRunning == true) CompleteAndApply();

			UnityEngine.Rendering.RenderPipelineManager.beginCameraRendering -= HandleCameraPreRender;
			Camera.onPreCull -= HandleCameraPreRenderBiRP;

			DestroyImmediate(transmittanceLut);
			DestroyImmediate(lightingLut);
			DestroyImmediate(radianceLut);

			Instances.Remove(node); node = null;
		}

		private void HandleCameraPreRenderBiRP(Camera camera)
		{
			HandleCameraPreRender(default, camera);
		}

		private void HandleCameraPreRender(UnityEngine.Rendering.ScriptableRenderContext context, Camera finalCamera)
		{
			if (material == null || finalCamera == null) return;
			if (SgtVolumeCamera.Instances.Count > 0 && SgtVolumeCamera.HasCamera(finalCamera) == false) return;

			var center     = transform.position;
			var direction  = Vector3.Normalize(finalCamera.transform.position - center);
			var localScale = Vector3.one * CwHelper.Divide(OuterRadius, 0.5f / sphereInflate);

			lossyScale = Vector3.Scale(transform.lossyScale, localScale);
			drawMatrix = Matrix4x4.TRS(center, transform.rotation, lossyScale);

			ApplySettings(properties, finalCamera);

			var drawMaterial = material;
			var bounds       = SgtVolumeRenderer.ScaleToFarClipPlane(new Bounds(transform.position, lossyScale), finalCamera, -cameraOffset);

			OnPreDraw?.Invoke(ref drawMaterial, properties, bounds, finalCamera);

			if (drawMaterial != null)
			{
				properties.SetMatrix(_SGT_ObjectToWorld, drawMatrix);
				properties.SetMatrix(_SGT_WorldToObject, drawMatrix.inverse);

				Graphics.DrawMeshInstancedProcedural(SphereMesh, 0, drawMaterial, bounds, 1, properties, UnityEngine.Rendering.ShadowCastingMode.Off, false, gameObject.layer, finalCamera);
			}

			if (finalCamera == SgtVolumeCamera.GetPrimaryCamera())
			{
				mainCameraBrightness = 0.0f;

				foreach (var light in SgtLight.Find(-1, transform.position))
				{
					var lightPosition  = default(Vector3);
					var lightDirection = default(Vector3);
					var lightColor     = default(Color);
					var lightIntensity = default(float);

					LightAndShadow.SgtLight.Calculate(light, center, innerMeshRadius, null, null, ref lightPosition, ref lightDirection, ref lightColor, ref lightIntensity);
					mainCameraBrightness += math.smoothstep(0.0f, 1.0f, math.saturate(math.dot(direction, lightDirection) * 5.0f + 0.5f)) * lightIntensity;
				}
			}
		}

		protected virtual void LateUpdate()
		{
			UpdateSkyLut();
		}

		protected virtual void OnDestroy()
		{
			DestroyImmediate(blitMaterial);
		}

#if UNITY_EDITOR
		protected virtual void OnDrawGizmosSelected()
		{
			if (isActiveAndEnabled == true)
			{
				Gizmos.matrix = transform.localToWorldMatrix;
				Gizmos.DrawWireSphere(Vector3.zero, innerMeshRadius);
				Gizmos.DrawWireSphere(Vector3.zero, innerMeshRadius + height);
			}
		}
#endif
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Sky
{
	[UnityEditor.CanEditMultipleObjects]
	[UnityEditor.CustomEditor(typeof(SgtSky))]
	public class SgtSky_Editor : CwEditor
	{
		protected override void OnInspector()
		{
			SgtSky tgt; SgtSky[] tgts; GetTargets(out tgt, out tgts);
			var markLutDirty = false;

			BeginError(Any(tgts, t => t.Material == null));
				Draw("material", "The material used to render this component.\n\nNOTE: This material must use the <b>Space Graphics Toolkit/Sky</b> shader. You cannot use a normal shader.");
			EndError();
			Draw("color", "The color tint of the sky.");
			Draw("brightness", "The <b>Color.rgb</b> values will be multiplied by this.");
			Draw("contrast", "The contrast of the sky color grading.");
			Draw("saturation", "The saturation of the sky color grading.");
			Draw("ambientTint", "If you use the <b>SgtSkyLighter</b> to apply ambient like to the dark side of the planet surface, this allows you to tint it.");

			Separator();

			BeginError(Any(tgts, t => t.InnerMeshRadius <= 0.0f));
				Draw("innerMeshRadius", ref markLutDirty, "The radius of the meshes set in the SgtSharedMaterial.");
			EndError();
			Draw("solidCoreOffset", "When <b>SolidCore</b> is enabled, the inner occlusion sphere will stay at least this far below the camera.");

			Separator();

			BeginError(Any(tgts, t => t.Height <= 0.0f));
				Draw("height", ref markLutDirty, "This allows you to set how high the atmosphere extends above the surface of the planet in local space.");
			EndError();
			BeginError(Any(tgts, t => t.Density <= 0.0f));
				Draw("density", ref markLutDirty, "This allows you to adjust the fog level of the atmosphere.");
			EndError();
			BeginError(Any(tgts, t => t.Weight <= 0.0f));
				Draw("weight", "This allows you to bias the fog downward, so it's stronger on the terrain, and applies less to clouds.");
			EndError();
			Draw("cameraOffset", "This allows you to offset the camera distance in world space when rendering the atmosphere, giving you fine control over the render order.");
			Draw("revealStars", "This allows you to control how easy it is to see the stars and other objects outside the atmosphere when it's dark.");
			Draw("depthOpaque", "This allows you to control how fast the opacity of the sky increases as the camera descends.");

			Separator();

			Draw("rayleighColor", ref markLutDirty, "The Rayleigh scattering color.");
			Draw("rayleighMultiplier", ref markLutDirty, "The Rayleigh scattering color is multiplied by this.");
			Draw("rayleighHeight", ref markLutDirty, "The 0..1 altitude where Rayleigh scattering dominates.");

			Separator();

			Draw("mieAbsorb", ref markLutDirty, "The Mie absorption.");
			Draw("mieMultiplier", ref markLutDirty, "The Mie scattering color is multiplied by this.");
			Draw("mieHeight", ref markLutDirty, "The 0..1 altitude where Mie scattering dominates.");
			Draw("mieAsymmetry", "The Mie scattering asymmetry factor.");
			Draw("mieAsymmetry2", "The secondary Mie scattering asymmetry factor for the sun.");

			Separator();

			Draw("ozoneColor", ref markLutDirty, "The ozone absorption color.");
			Draw("ozoneMultiplier", ref markLutDirty, "The ozone absorption color is multiplied by this.");
			Draw("ozoneHeight", ref markLutDirty, "The 0..1 altitude where ozone absorption dominates.");
			Draw("ozoneThickness", ref markLutDirty, "The 0..1 thickness ozone absorption dominates.");

			Separator();

			Draw("albedoTex", "The albedo texture applied to the sky.\n\nNOTE: This requires <b>Material</b> to have the <b>ALBEDO</b> setting enabled.");
			Draw("exposure", "The brightness applied before tone mapping.");

			Separator();

			Draw("emissionColor", ref markLutDirty, "The emission color of the sky.");
			Draw("emissionBrightness", ref markLutDirty, "The <b>EmissionColor.rgb</b> values will be multiplied by this.");

			Separator();

			Draw("snowMask", "Equirectangular mask texture for snow. White = snow down to sea level, Black = snow only above SnowHeight.");
			Draw("snowInvert", "Invert the SnowMask data?");
			Draw("snowShift", "Offset the SnowMask latitude toward or away from the poles.");
			Draw("snowColor", "The base tint color of the snow.");
			Draw("snowHeight", "The height above sea level where snow begins in unmasked (black) regions.");
			Draw("snowFalloff", "The height range over which bare ground transitions into snow.");

			Separator();

			if (Button("Randomize Rayleigh Hue") == true) Each(tgts, t => t.RandomizeRayleighHue(), true, true);
			if (markLutDirty == true) Each(tgts, t => t.MarkLutDirty());

			SgtVolumeCamera_Editor.Require();
			SgtVolumeManager_Editor.Require();
		}

		[UnityEditor.MenuItem("GameObject/CW/Space Graphics Toolkit/Sky", false, 10)]
		public static void CreateMenuItem()
		{
			var parent   = CwHelper.GetSelectedParent();
			var instance = SgtSky.Create(parent != null ? parent.gameObject.layer : 0, parent);
			CwHelper.SelectAndPing(instance);
		}
	}
}
#endif
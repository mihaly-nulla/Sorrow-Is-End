using UnityEngine;
using CW.Common;
using Unity.Mathematics;
using SpaceGraphicsToolkit.Volumetrics;

namespace SpaceGraphicsToolkit.Cloud
{
	/// <summary>This component renders infinite precipitation effects around the camera, driven by a cloud coverage texture and a snow mask texture.</summary>
	[AddComponentMenu("Space Graphics Toolkit/SGT Cloud Precipitation")]
	public class SgtCloudPrecipitation : MonoBehaviour
	{
		/// <summary>Which layer of the parent cloud to use (0..3).</summary>
		public int CloudLayerIndex { set { cloudLayerIndex = value; } get { return cloudLayerIndex; } } [SerializeField] [Range(0, 3)] private int cloudLayerIndex = 0;

		/// <summary>The material used to render the weather. NOTE: This must use the <b>SGT / CloudPrecipitation</b> shader.</summary>
		public Material Material { set { material = value; } get { return material; } } [SerializeField] private Material material;

		/// <summary>The amount of weather particles used to render the effect.</summary>
		public int Count { set { count = value; } get { return count; } } [SerializeField] private int count = 5000;

		/// <summary>The maximum camera distance particles can appear in world space.</summary>
		public float Range { set { range = value; } get { return range; } } [SerializeField] private float range = 10.0f;

		/// <summary>Coverage value below this will have no weather, above will be 0..1 precipitation.</summary>
		public float CoverageThreshold { set { coverageThreshold = value; } get { return coverageThreshold; } } [SerializeField] [Range(0.0f, 1.0f)] private float coverageThreshold = 0.5f;

		/// <summary>The texture used for individual rain droplets.</summary>
		public Texture2D RainTex { set { rainTex = value; } get { return rainTex; } } [SerializeField] private Texture2D rainTex;

		/// <summary>Multiplies the overall amount of rain.</summary>
		public float RainAmount { set { rainAmount = value; } get { return rainAmount; } } [SerializeField] [Range(0.0f, 10.0f)] private float rainAmount = 1.0f;

		/// <summary>The speed at which the rain falls.</summary>
		public float RainSpeed { set { rainSpeed = value; } get { return rainSpeed; } } [SerializeField] private float rainSpeed = 0.5f;

		/// <summary>The rain particle brightness will be multiplied by this.</summary>
		public float RainBrightness { set { rainBrightness = value; } get { return rainBrightness; } } [SerializeField] private float rainBrightness = 1.0f;

		/// <summary>The thickness of rain particles in world space.</summary>
		public float RainThickness { set { rainThickness = value; } get { return rainThickness; } } [SerializeField] private float rainThickness = 0.02f;

		/// <summary>The length of rain particles in world space.</summary>
		public float RainLength { set { rainLength = value; } get { return rainLength; } } [SerializeField] private float rainLength = 0.2f;

		/// <summary>The texture used for individual snow flakes.</summary>
		public Texture2D SnowTex { set { snowTex = value; } get { return snowTex; } } [SerializeField] private Texture2D snowTex;

		/// <summary>Multiplies the overall amount of snow.</summary>
		public float SnowAmount { set { snowAmount = value; } get { return snowAmount; } } [SerializeField] [Range(0.0f, 10.0f)] private float snowAmount = 1.0f;

		/// <summary>The speed at which the snow falls.</summary>
		public float SnowSpeed { set { snowSpeed = value; } get { return snowSpeed; } } [SerializeField] private float snowSpeed = 0.05f;

		/// <summary>The snow particle brightness will be multiplied by this.</summary>
		public float SnowBrightness { set { snowBrightness = value; } get { return snowBrightness; } } [SerializeField] private float snowBrightness = 1.0f;

		/// <summary>The uniform size of snow particles in world space.</summary>
		public float SnowSize { set { snowSize = value; } get { return snowSize; } } [SerializeField] private float snowSize = 0.03f;

		/// <summary>The frequency of the horizontal snow sway.</summary>
		public float SnowSwayFreq { set { snowSwayFreq = value; } get { return snowSwayFreq; } } [SerializeField] private float snowSwayFreq = 0.5f;

		/// <summary>The amplitude of the horizontal snow sway.</summary>
		public float SnowSwayAmp { set { snowSwayAmp = value; } get { return snowSwayAmp; } } [SerializeField] private float snowSwayAmp = 2.0f;

		/// <summary>The size of the ripples in world space.</summary>
		public float RipplesScale { set { ripplesScale = value; } get { return ripplesScale; } } [SerializeField] private float ripplesScale = 2.0f;

		/// <summary>The animation speed of the ripples.</summary>
		public float RipplesSpeed { set { ripplesSpeed = value; } get { return ripplesSpeed; } } [SerializeField] [Range(0.0f, 5.0f)] private float ripplesSpeed = 1.0f;

		/// <summary>The ripples strength will be multiplied by this.</summary>
		public float RipplesStrength { set { ripplesStrength = value; } get { return ripplesStrength; } } [SerializeField] [Range(0.0f, 2.0f)] private float ripplesStrength = 0.5f;

		/// <summary>Should the weather cast shadows?</summary>
		public bool CastShadows { set { castShadows = value; } get { return castShadows; } } [SerializeField] private bool castShadows;

		/// <summary>The multiplier applied to the camera velocity when calculating particle stretching.</summary>
		public float CameraVelocityMultiplier { set { cameraVelocityMultiplier = value; } get { return cameraVelocityMultiplier; } } [SerializeField] private float cameraVelocityMultiplier = 0.01f;

		/// <summary>The maximum velocity speed cap for camera-induced particle stretching.</summary>
		public float CameraVelocityCap { set { cameraVelocityCap = value; } get { return cameraVelocityCap; } } [SerializeField] private float cameraVelocityCap = 25.0f;

		/// <summary>This allows you to control how much the particles will fade out when the camera moves fast. If you set this to 0 then there will be no fading, and the particles won't fade when stretching, and it will look like you're travelling at warp speed.</summary>
		public float CameraVelocityFade { set { cameraVelocityFade = value; } get { return cameraVelocityFade; } } [SerializeField] [Range(0.0f, 1.0f)] private float cameraVelocityFade = 0.25f;

		[System.NonSerialized] private Mesh                  generatedMesh;
		[System.NonSerialized] private MaterialPropertyBlock properties;
		[System.NonSerialized] private Vector3               offset;
		[System.NonSerialized] private Vector3               expectedPosition;
		[System.NonSerialized] private SgtCloud              cachedCloud;
		[System.NonSerialized] private float                 rainIntensity;
		[System.NonSerialized] private float                 snowIntensity;
		[System.NonSerialized] private float                 wetness;
		[System.NonSerialized] private Matrix4x4             ripplesMatrixA;
		[System.NonSerialized] private Matrix4x4             ripplesMatrixB;
		[System.NonSerialized] private float                 ripplesBlend = -1.0f;
		[System.NonSerialized] private float                 ripplesPosition;

		private static SgtCloudPrecipitation activeWeather;

		private static readonly int _SGT_StretchDirection       = Shader.PropertyToID("_SGT_StretchDirection");
		private static readonly int _SGT_WrapSize               = Shader.PropertyToID("_SGT_WrapSize");
		private static readonly int _SGT_Offset                 = Shader.PropertyToID("_SGT_Offset");
		private static readonly int _SGT_Brightness             = Shader.PropertyToID("_SGT_Brightness");
		private static readonly int _SGT_RainTex                = Shader.PropertyToID("_SGT_RainTex");
		private static readonly int _SGT_RainData               = Shader.PropertyToID("_SGT_RainData");
		private static readonly int _SGT_RainAmount             = Shader.PropertyToID("_SGT_RainAmount");
		private static readonly int _SGT_SnowTex                = Shader.PropertyToID("_SGT_SnowTex");
		private static readonly int _SGT_SnowData               = Shader.PropertyToID("_SGT_SnowData");
		private static readonly int _SGT_SnowSway               = Shader.PropertyToID("_SGT_SnowSway");
		private static readonly int _SGT_CameraVelocityData     = Shader.PropertyToID("_SGT_CameraVelocityData");
		private static readonly int _SGT_WeatherData            = Shader.PropertyToID("_SGT_WeatherData");
		private static readonly int _SGT_WeatherCloudTex        = Shader.PropertyToID("_SGT_WeatherCloudTex");
		private static readonly int _SGT_WeatherCloudMat        = Shader.PropertyToID("_SGT_WeatherCloudMat");
		private static readonly int _SGT_WeatherCloudData       = Shader.PropertyToID("_SGT_WeatherCloudData");
		private static readonly int _SGT_WeatherChannel         = Shader.PropertyToID("_SGT_WeatherChannel");
		private static readonly int _SGT_WeatherRipplesMatrixA  = Shader.PropertyToID("_SGT_WeatherRipplesMatrixA");
		private static readonly int _SGT_WeatherRipplesMatrixB  = Shader.PropertyToID("_SGT_WeatherRipplesMatrixB");
		private static readonly int _SGT_WeatherRipplesData     = Shader.PropertyToID("_SGT_WeatherRipplesData");

		private static readonly int _SGT_WeatherPlanet     = Shader.PropertyToID("_SGT_WeatherPlanet");
		private static readonly int _SGT_WeatherSnowMask   = Shader.PropertyToID("_SGT_WeatherSnowMask");
		private static readonly int _SGT_WeatherSnowMat    = Shader.PropertyToID("_SGT_WeatherSnowMat");
		private static readonly int _SGT_WeatherSnowInvert = Shader.PropertyToID("_SGT_WeatherSnowInvert");
		private static readonly int _SGT_WeatherSnowShift  = Shader.PropertyToID("_SGT_WeatherSnowShift");
		private static readonly int _SGT_WeatherSnowColor  = Shader.PropertyToID("_SGT_WeatherSnowColor");

		public void GetWeatherIntensity(Vector3 worldPos, out float outRain, out float outSnow)
		{
			outRain = 0.0f;
			outSnow = 0.0f;

			if (cachedCloud == null) return;

			var coverageTex2D = cachedCloud.CoverageTex as Texture2D;
			if (coverageTex2D == null) return;

			var cloudPos = cachedCloud.transform.InverseTransformPoint(worldPos);
			var coverage = 0.0f;

			if (coverageTex2D.isReadable)
			{
				var channel    = SgtCloud.ChannelType.Red;
				var cloudCoord = SgtCloud.DirectionToEquirectangular(cloudPos);
				var pixel      = coverageTex2D.GetPixelBilinear(cloudCoord.x, cloudCoord.y);

				if (cachedCloud.CloudLayers != null && cloudLayerIndex >= 0 && cloudLayerIndex < cachedCloud.CloudLayers.Count)
				{
					channel = cachedCloud.CloudLayers[cloudLayerIndex].SampleChannel;
				}

				switch (channel)
				{
					case SgtCloud.ChannelType.Red:   coverage = pixel.r; break;
					case SgtCloud.ChannelType.Green: coverage = pixel.g; break;
					case SgtCloud.ChannelType.Blue:  coverage = pixel.b; break;
					case SgtCloud.ChannelType.Alpha: coverage = pixel.a; break;
				}
			}

			var sky                 = cachedCloud.Sky;
			var snowMask            = sky != null ? sky.SampleSnowMask(worldPos) : 0.0f;
			var baseSnowHeight      = sky != null ? sky.SnowHeight : 500.0f;
			var snowFalloff         = sky != null ? sky.SnowFalloff : 100.0f;
			var effectiveSnowHeight = baseSnowHeight * (1.0f - snowMask);
			var weatherMask         = Mathf.Clamp01((coverage - coverageThreshold) / Mathf.Max(0.0001f, 1.0f - coverageThreshold));
			var innerR              = sky != null ? sky.InnerMeshRadius : cachedCloud.InnerRadius;
			var planetPos           = (double3)(float3)cachedCloud.transform.position;
			var worldPosD           = (double3)(float3)worldPos;
			var radial              = worldPosD - planetPos;
			var radialDist          = math.length(radial);
			var cameraAltitude      = Mathf.Max(0.0f, (float)(radialDist - innerR));
			var layerMid            = 0.5f;
			var snowFraction        = Mathf.Clamp01((cameraAltitude - effectiveSnowHeight) / Mathf.Max(0.0001f, snowFalloff));

			snowFraction *= snowFraction;

			if (cachedCloud.CloudLayers != null && cloudLayerIndex >= 0 && cloudLayerIndex < cachedCloud.CloudLayers.Count)
			{
				var layer = cachedCloud.CloudLayers[cloudLayerIndex];
				layerMid = (layer.Bottom + layer.Top) * 0.5f;
			}

			var outerR         = Mathf.Lerp(cachedCloud.InnerRadius, cachedCloud.OuterRadius, layerMid);
			var distFromCenter = cloudPos.magnitude;
			var radiusRange    = Mathf.Max(0.0001f, outerR - innerR);
			var fadeMargin     = radiusRange * 0.1f;
			var innerFade      = ShaderSmoothStep(innerR - fadeMargin, innerR, distFromCenter);
			var outerFade      = 1.0f - ShaderSmoothStep(outerR, outerR + fadeMargin, distFromCenter);
			var radialFade     = innerFade * outerFade;
			var rainFraction   = 1.0f - snowFraction;

			outRain = weatherMask * rainFraction * rainAmount * radialFade;
			outSnow = weatherMask * snowFraction * snowAmount * radialFade;
		}

		private static float ShaderSmoothStep(float edge0, float edge1, float x)
		{
			var t = Mathf.Clamp01((x - edge0) / (edge1 - edge0));
			return t * t * (3.0f - 2.0f * t);
		}

		public void MarkMeshDirty()
		{
			DestroyImmediate(generatedMesh);
		}

		protected virtual void OnEnable()
		{
			if (properties == null)
			{
				properties = new MaterialPropertyBlock();
			}

			cachedCloud = GetComponentInParent<SgtCloud>();
			if (cachedCloud != null)
			{
				cachedCloud.OnUpdateWeather += HandleUpdateWeather;
			}

			GenerateMesh();

			Camera.onPreCull += HandleCameraPreRender;
			UnityEngine.Rendering.RenderPipelineManager.beginCameraRendering += HandleCameraPreRender;
		}

		protected virtual void OnDisable()
		{
			if (activeWeather == this)
			{
				ClearGlobalWeather();
			}

			if (cachedCloud != null)
			{
				cachedCloud.OnUpdateWeather -= HandleUpdateWeather;
			}

			Camera.onPreCull -= HandleCameraPreRender;
			UnityEngine.Rendering.RenderPipelineManager.beginCameraRendering -= HandleCameraPreRender;

			DestroyImmediate(generatedMesh);
		}

		private Matrix4x4 GenerateRippleMatrix(Camera finalCamera, float scale, float degrees)
		{
			var up = cachedCloud != null ? (finalCamera.transform.position - cachedCloud.transform.position).normalized : Vector3.up;
			if (up.sqrMagnitude == 0.0f) up = Vector3.up;

			var rot = Quaternion.LookRotation(up) * Quaternion.Euler(0.0f, 0.0f, degrees);
			return Matrix4x4.Scale(Vector3.one / Mathf.Max(0.0001f, scale)) * Matrix4x4.Rotate(Quaternion.Inverse(rot));
		}

		private void WriteGlobalWeather()
		{
			var sky         = cachedCloud.Sky;
			var innerR      = sky != null ? sky.InnerMeshRadius : cachedCloud.InnerRadius;
			var cloudTex    = cachedCloud.GeneratedCoverageTexture != null ? (Texture)cachedCloud.GeneratedCoverageTexture : cachedCloud.CoverageTex;
			var snowMask    = sky != null ? sky.SnowMask : null;
			var snowMat     = sky != null ? sky.transform.worldToLocalMatrix : cachedCloud.transform.worldToLocalMatrix;
			var snowInvert  = sky != null && sky.SnowInvert ? 1.0f : 0.0f;
			var snowShift   = sky != null ? sky.SnowShift : 0.0f;
			var snowColor   = sky != null ? sky.SnowColor : new Color(0.96f, 0.97f, 1.0f);
			var snowHeight  = sky != null ? sky.SnowHeight : 500.0f;
			var snowFalloff = sky != null ? sky.SnowFalloff : 100.0f;
			var channel     = SgtCloud.ChannelType.Red;

			if (cachedCloud.CloudLayers != null && cloudLayerIndex >= 0 && cloudLayerIndex < cachedCloud.CloudLayers.Count)
			{
				channel = cachedCloud.CloudLayers[cloudLayerIndex].SampleChannel;
			}

			var channelMask = Vector4.zero;
			channelMask[(int)channel] = 1.0f;

			Shader.SetGlobalVector(_SGT_WeatherPlanet, new Vector4(cachedCloud.transform.position.x, cachedCloud.transform.position.y, cachedCloud.transform.position.z, innerR));
			Shader.SetGlobalVector(_SGT_WeatherData, new Vector4(snowHeight, 1.0f / Mathf.Max(0.0001f, snowFalloff), Mathf.Clamp01(rainIntensity), wetness));
			Shader.SetGlobalTexture(_SGT_WeatherSnowMask, snowMask != null ? snowMask : Texture2D.blackTexture);
			Shader.SetGlobalMatrix(_SGT_WeatherSnowMat, snowMat);
			Shader.SetGlobalFloat(_SGT_WeatherSnowInvert, snowInvert);
			Shader.SetGlobalFloat(_SGT_WeatherSnowShift, snowShift);
			Shader.SetGlobalColor(_SGT_WeatherSnowColor, snowColor);
			Shader.SetGlobalTexture(_SGT_WeatherCloudTex, cloudTex != null ? cloudTex : Texture2D.blackTexture);
			Shader.SetGlobalMatrix(_SGT_WeatherCloudMat, cachedCloud.transform.worldToLocalMatrix);
			Shader.SetGlobalVector(_SGT_WeatherCloudData, new Vector4(coverageThreshold, 1.0f / Mathf.Max(0.0001f, 1.0f - coverageThreshold), 0.0f, 0.0f));
			Shader.SetGlobalVector(_SGT_WeatherChannel, channelMask);

			var activeRipples = ripplesStrength * Mathf.Clamp01(rainIntensity);
			if (activeRipples > 0.0f)
			{
				Shader.SetGlobalMatrix(_SGT_WeatherRipplesMatrixA, ripplesMatrixA);
				Shader.SetGlobalMatrix(_SGT_WeatherRipplesMatrixB, ripplesMatrixB);
				Shader.SetGlobalVector(_SGT_WeatherRipplesData, new Vector4(activeRipples, ripplesPosition, ripplesBlend, 0.0f));
			}
			else
			{
				Shader.SetGlobalVector(_SGT_WeatherRipplesData, Vector4.zero);
			}
		}

		private static void ClearGlobalWeather()
		{
			activeWeather = null;
			Shader.SetGlobalVector(_SGT_WeatherData, Vector4.zero);
			Shader.SetGlobalVector(_SGT_WeatherRipplesData, Vector4.zero);
			Shader.SetGlobalTexture(_SGT_WeatherSnowMask, Texture2D.blackTexture);
			Shader.SetGlobalFloat(_SGT_WeatherSnowInvert, 0.0f);
			Shader.SetGlobalFloat(_SGT_WeatherSnowShift, 0.0f);
			Shader.SetGlobalColor(_SGT_WeatherSnowColor, new Color(0.96f, 0.97f, 1.0f));
		}

		private void HandleUpdateWeather(Bounds bounds, Camera finalCamera)
		{
			if (cachedCloud == null) return;

			CheckPosition();

			var center     = (double3)(float3)transform.position;
			var delta      = (double3)(float3)finalCamera.transform.position - center;
			var cameraN    = math.normalize(delta);
			var brightness = CalculateBrightness(cameraN);

			GetWeatherIntensity(finalCamera.transform.position, out rainIntensity, out snowIntensity);

			var targetWet = Mathf.Clamp01(rainIntensity);
			wetness = Mathf.MoveTowards(wetness, targetWet, Time.deltaTime * (targetWet > wetness ? 0.25f : 0.05f));

			ripplesPosition += ripplesSpeed * Time.deltaTime;

			if (ripplesBlend >= 0.0f)
			{
				ripplesBlend += Time.deltaTime * ripplesSpeed;

				if (ripplesBlend > 1.0f)
				{
					ripplesMatrixA = ripplesMatrixB;
					ripplesMatrixB = GenerateRippleMatrix(finalCamera, ripplesScale, UnityEngine.Random.value * 360.0f);
					ripplesBlend  %= 1.0f;
				}
			}
			else
			{
				ripplesMatrixA = GenerateRippleMatrix(finalCamera, ripplesScale, UnityEngine.Random.value * 360.0f);
				ripplesMatrixB = GenerateRippleMatrix(finalCamera, ripplesScale, UnityEngine.Random.value * 360.0f);
				ripplesBlend   = 0.0f;
			}

			properties.SetFloat(_SGT_Brightness, brightness);
			properties.SetVector(_SGT_WrapSize, new Vector4(range * 2.0f, CwHelper.Reciprocal(range * 2.0f), 0.0f, 0.0f));
			properties.SetVector(_SGT_Offset, offset);
			properties.SetTexture(_SGT_RainTex, rainTex != null ? rainTex : Texture2D.whiteTexture);
			properties.SetVector(_SGT_RainData, new Vector4(rainSpeed, rainBrightness, rainLength, rainThickness));
			properties.SetFloat(_SGT_RainAmount, rainIntensity);
			properties.SetTexture(_SGT_SnowTex, snowTex != null ? snowTex : Texture2D.whiteTexture);
			properties.SetVector(_SGT_SnowData, new Vector4(snowSpeed, snowBrightness, snowSize, snowIntensity));
			properties.SetVector(_SGT_SnowSway, new Vector4(snowSwayFreq, snowSwayAmp, 0.0f, 0.0f));
			properties.SetVector(_SGT_CameraVelocityData, new Vector4(cameraVelocityMultiplier, cameraVelocityCap, cameraVelocityFade));

			if (generatedMesh == null)
			{
				GenerateMesh();
			}
		}

		private float CalculateBrightness(double3 camNormal)
		{
			var brightness = 0.0f;
			var direction  = (float3)camNormal;

			if (cachedCloud != null && cachedCloud.Sky != null)
			{
				var lightDot = math.smoothstep(0.0f, 1.0f, math.saturate(math.dot(direction, cachedCloud.Sky.LightDirection) * 5.0f + 0.5f));
				brightness += lightDot * cachedCloud.Sky.LightIntensity;
			}

			return brightness;
		}

		private void CheckPosition()
		{
			var currentPosition = transform.position;

			if (expectedPosition != currentPosition)
			{
				offset += currentPosition - expectedPosition;

				offset.x = Mathf.Repeat(offset.x, range * 2.0f);
				offset.y = Mathf.Repeat(offset.y, range * 2.0f);
				offset.z = Mathf.Repeat(offset.z, range * 2.0f);

				expectedPosition = currentPosition;
			}
		}

		private void HandleCameraPreRender(UnityEngine.Rendering.ScriptableRenderContext context, Camera camera)
		{
			HandleCameraPreRender(camera);
		}

		private void HandleCameraPreRender(Camera camera)
		{
			if (camera == null) return;
			if (SgtVolumeCamera.Instances.Count > 0 && SgtVolumeCamera.HasCamera(camera) == false) return;
			if (camera.cameraType != CameraType.Game && camera.cameraType != CameraType.SceneView) return;

			UpdateGlobalWeather(camera);

			if (generatedMesh != null && material != null)
			{
				var gravityDown = Vector3.Normalize(transform.position - camera.transform.position);
				if (gravityDown.sqrMagnitude == 0.0f) gravityDown = Vector3.down;

				properties.SetVector(_SGT_StretchDirection, gravityDown);

				Graphics.DrawMesh(generatedMesh, Matrix4x4.Translate(camera.transform.position), material, gameObject.layer, camera, 0, properties, castShadows, false);
			}
		}

		private void UpdateGlobalWeather(Camera camera)
		{
			if (cachedCloud == null) return;

			var camPos   = camera.transform.position;
			var maxRange = cachedCloud.OuterRadius * 1.5f;
			var myDistSq = (camPos - cachedCloud.transform.position).sqrMagnitude;

			if (myDistSq <= maxRange * maxRange)
			{
				if (activeWeather == null || activeWeather == this || activeWeather.cachedCloud == null || myDistSq < (camPos - activeWeather.cachedCloud.transform.position).sqrMagnitude)
				{
					activeWeather = this;
					WriteGlobalWeather();
				}
			}
			else if (activeWeather == this)
			{
				ClearGlobalWeather();
			}
		}

		private void GenerateMesh()
		{
			var vertices  = new Vector3[count * 4];
			var uv        = new Vector4[count * 4];
			var triangles = new int[count * 6];

			for (int i = 0; i < count; i++)
			{
				var position = new Vector3(UnityEngine.Random.Range(-0.5f, 0.5f), UnityEngine.Random.Range(-0.5f, 0.5f), UnityEngine.Random.Range(-0.5f, 0.5f));
				var seed     = UnityEngine.Random.value;

				vertices[i * 4 + 0] = position;
				vertices[i * 4 + 1] = position;
				vertices[i * 4 + 2] = position;
				vertices[i * 4 + 3] = position;

				uv[i * 4 + 0] = new Vector4(-1.0f,  1.0f,  0.5f, seed);
				uv[i * 4 + 1] = new Vector4( 1.0f,  1.0f, -0.5f, seed);
				uv[i * 4 + 2] = new Vector4(-1.0f, -1.0f,  0.5f, seed);
				uv[i * 4 + 3] = new Vector4( 1.0f, -1.0f, -0.5f, seed);

				triangles[i * 6 + 0] = i * 4 + 0;
				triangles[i * 6 + 1] = i * 4 + 1;
				triangles[i * 6 + 2] = i * 4 + 2;
				triangles[i * 6 + 3] = i * 4 + 3;
				triangles[i * 6 + 4] = i * 4 + 2;
				triangles[i * 6 + 5] = i * 4 + 1;
			}

			generatedMesh             = new Mesh();
			generatedMesh.hideFlags   = HideFlags.HideAndDontSave;
			generatedMesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
			generatedMesh.bounds      = new Bounds(Vector3.zero, Vector3.one * 100);

			generatedMesh.SetVertices(vertices);
			generatedMesh.SetUVs(0, uv);
			generatedMesh.SetTriangles(triangles, 0);
		}
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Cloud
{
	[UnityEditor.CanEditMultipleObjects]
	[UnityEditor.CustomEditor(typeof(SgtCloudPrecipitation))]
	public class SgtCloudPrecipitation_Editor : CwEditor
	{
		protected override void OnInspector()
		{
			base.OnInspector();

			Separator();

			SgtCloudPrecipitation tgt; SgtCloudPrecipitation[] tgts; GetTargets(out tgt, out tgts);

			var markMeshDirty = false;

			Draw("cloudLayerIndex", "Which layer of the parent cloud to use (0..3).");
			Draw("material", "The material used to render the weather.\n\nNOTE: This must use the <b>SGT / CloudRain</b> shader.");
			Draw("count", ref markMeshDirty, "The amount of particles used to render the effect.");
			Draw("range", "The maximum camera distance particles can appear in world space.");

			Separator();

			Draw("coverageThreshold", "Coverage value below this will have no weather, above will be 0..1 precipitation.");

			Separator();

			Draw("rainTex", "The texture used for individual rain droplets.");
			Draw("rainAmount", "Multiplies the overall amount of rain.");
			Draw("rainSpeed", "The speed at which the rain falls.");
			Draw("rainBrightness", "The rain particle brightness will be multiplied by this.");
			Draw("rainThickness", "The thickness of rain particles in world space.");
			Draw("rainLength", "The length of rain particles in world space.");

			Separator();

			Draw("snowTex", "The texture used for individual snow flakes.");
			Draw("snowAmount", "Multiplies the overall amount of snow.");
			Draw("snowSpeed", "The speed at which the snow falls.");
			Draw("snowBrightness", "The snow particle brightness will be multiplied by this.");
			Draw("snowSize", "The uniform size of snow particles in world space.");
			Draw("snowSwayFreq", "The frequency of the horizontal snow sway.");
			Draw("snowSwayAmp", "The amplitude of the horizontal snow sway.");

			Separator();

			Draw("ripplesScale", "The size of the ripples in world space.");
			Draw("ripplesSpeed", "The animation speed of the ripples.");
			Draw("ripplesStrength", "The ripples strength will be multiplied by this.");

			Separator();

			Draw("castShadows", "Should the weather cast shadows?");
			Draw("cameraVelocityMultiplier", "The multiplier applied to the camera velocity when calculating particle stretching.");
			Draw("cameraVelocityCap", "The maximum velocity speed cap for camera-induced particle stretching.");
			Draw("cameraVelocityFade", "This allows you to control how much the particles will fade out when the camera moves fast. If you set this to 0 then there will be no fading, and the particles won't fade when stretching, and it will look like you're travelling at warp speed.");

			Separator();

			BeginDisabled();
				DrawIntensity(tgt);
			EndDisabled();

			if (markMeshDirty)
			{
				Each(tgts, t => t.MarkMeshDirty(), true, true);
			}
		}

		private void DrawIntensity(SgtCloudPrecipitation tgt)
		{
			var cameraRainAmountStr = "N/A";
			var cameraSnowAmountStr = "N/A";

			if (Camera.main != null)
			{
				var cachedCloud = tgt.GetComponentInParent<SgtCloud>();
				if (cachedCloud != null && cachedCloud.CoverageTex != null)
				{
					var covTex2D  = cachedCloud.CoverageTex as Texture2D;
					var snowTex2D = cachedCloud.Sky != null ? cachedCloud.Sky.SnowMask as Texture2D : null;
					if (covTex2D != null && covTex2D.isReadable && (snowTex2D == null || snowTex2D.isReadable))
					{
						tgt.GetWeatherIntensity(Camera.main.transform.position, out var outRain, out var outSnow);
						cameraRainAmountStr = outRain.ToString("F3");
						cameraSnowAmountStr = outSnow.ToString("F3");
					}
					else
					{
						cameraRainAmountStr = "Texture(s) Not Readable";
						cameraSnowAmountStr = "Texture(s) Not Readable";
					}
				}
				else
				{
					cameraRainAmountStr = "No Coverage Texture / Cloud";
					cameraSnowAmountStr = "No Coverage Texture / Cloud";
				}
			}
			else
			{
				cameraRainAmountStr = "No Main Camera Found";
				cameraSnowAmountStr = "No Main Camera Found";
			}

			UnityEditor.EditorGUILayout.TextField("Main Cam Rain Intensity", cameraRainAmountStr);
			UnityEditor.EditorGUILayout.TextField("Main Cam Snow Intensity", cameraSnowAmountStr);
		}
	}
}
#endif
using UnityEngine;
using SpaceGraphicsToolkit.Sky;
using SpaceGraphicsToolkit.LightAndShadow;
using SpaceGraphicsToolkit.Volumetrics;
using CW.Common;

namespace SpaceGraphicsToolkit.Cloud
{
	/// <summary>This component allows you to add volumetric clouds to your scene that use a custom shape defined by a 2D texture.</summary>
	[ExecuteInEditMode]
	[AddComponentMenu("Space Graphics Toolkit/SGT Cloud Tile")]
	public class SgtCloudTile : SgtVolumeEffect
	{
		/// <summary>The Material used to render the cloud.
		/// NOTE: This must use the <b>SGT / CloudTile</b> shader.</summary>
		public Material Material { set { material = value; } get { return material; } } [SerializeField] private Material material;

		/// <summary>The shape of this cloud.
		/// NOTE: Only the red channel is used.</summary>
		public Texture2D Shape { set { shape = value; } get { return shape; } } [SerializeField] private Texture2D shape;

		/// <summary>The size of the cloud in local space.</summary>
		public float Size { set { size = value; } get { return size; } } [SerializeField] private float size = 100.0f;

		/// <summary>The altitude of the cloud in local space.</summary>
		public float Altitude { set { altitude = value; } get { return altitude; } } [SerializeField] private float altitude = 10.0f;

		/// <summary>The thickness of the cloud in local space.</summary>
		public float Thickness { set { thickness = value; } get { return thickness; } } [SerializeField] private float thickness = 5.0f;

		/// <summary>If you want atmospheric effects to apply to this cloud, drag and drop it into here.</summary>
		public SgtSky Sky { set { sky = value; } get { return sky; } } [SerializeField] private SgtSky sky;

		/// <summary>The resolution of the cloud shadow map.</summary>
		public int ShadowResolution { set { shadowResolution = value; } get { return shadowResolution; } } [SerializeField] private int shadowResolution = 128;

		/// <summary>The density of the cloud shadow map.</summary>
		public float ShadowDensity { set { shadowDensity = value; } get { return shadowDensity; } } [SerializeField] [Range(0.0f, 1.0f)] private float shadowDensity = 1.0f;

		/// <summary>The offset of the cloud shadow map.</summary>
		public float ShadowOffset { set { shadowOffset = value; } get { return shadowOffset; } } [SerializeField] private float shadowOffset = 0.0f;

		[System.NonSerialized]
		private static Mesh cubeMesh;

		[System.NonSerialized]
		private static Mesh quadMesh;

		[System.NonSerialized]
		private MaterialPropertyBlock properties;

		[System.NonSerialized]
		private Vector4 cloudShells;

		[System.NonSerialized]
		private RenderTexture generatedShadowTexture;
		
		private static int _SGT_BlueNoiseTex  = Shader.PropertyToID("_SGT_BlueNoiseTex");
		private static int _SGT_LightRotation = Shader.PropertyToID("_SGT_LightRotation");
		private static int _SGT_Shape         = Shader.PropertyToID("_SGT_Shape");
		private static int _SGT_ShapeSize     = Shader.PropertyToID("_SGT_ShapeSize");
		private static int _SGT_CloudShells   = Shader.PropertyToID("_SGT_CloudShells");
		private static int _SGT_CloudSize     = Shader.PropertyToID("_SGT_CloudSize");
		private static int _SGT_World2Sky     = Shader.PropertyToID("_SGT_World2Sky");
		private static int _SGT_Sky2Cloud     = Shader.PropertyToID("_SGT_Sky2Cloud");
		private static int _SGT_Cloud2Sky     = Shader.PropertyToID("_SGT_Cloud2Sky");

		public RenderTexture GeneratedShadowTexture
		{
			get
			{
				return generatedShadowTexture;
			}
		}

		protected override void OnEnable()
		{
			base.OnEnable();

			if (cubeMesh == null)
			{
				var go = GameObject.CreatePrimitive(PrimitiveType.Cube);

				go.hideFlags = HideFlags.DontSave;

				cubeMesh = go.GetComponent<MeshFilter>().sharedMesh;

				DestroyImmediate(go);
			}

			if (quadMesh == null)
			{
				var go = GameObject.CreatePrimitive(PrimitiveType.Quad);

				go.hideFlags = HideFlags.DontSave;

				quadMesh = go.GetComponent<MeshFilter>().sharedMesh;

				DestroyImmediate(go);
			}

			if (properties == null)
			{
				properties = new MaterialPropertyBlock();
			}

			Shader.SetGlobalTexture(_SGT_BlueNoiseTex, SgtVolumeManager.BlueNoiseTex);
		}

		protected override void OnDisable()
		{
			base.OnDisable();

			if (generatedShadowTexture != null)
			{
				generatedShadowTexture.Release();

				DestroyImmediate(generatedShadowTexture);

				generatedShadowTexture = null;
			}
		}

		private float SphereDepth(Vector3 point, float radius)
		{
			var p2 = point.x * point.x + point.z * point.z;

			if (p2 > radius * radius)
				return 0.0f;

			var t = point.y - Mathf.Sqrt(radius * radius - p2);

			return t >= 0 ? t : 0.0f;
		}

		protected virtual void Update()
		{
			if (sky != null)
			{
				var radius = sky.InnerMeshRadius + altitude;
				var depth  = SphereDepth(new Vector3(size * 0.5f, radius, size * 0.5f), radius);

				transform.localScale    = new Vector3(size, size, thickness + depth * 0.5f);
				transform.localPosition = transform.localRotation * new Vector3(0.0f, 0.0f, radius - depth * 0.25f);

				cloudShells.x = radius - thickness * 0.5f;
				cloudShells.y = radius + thickness * 0.5f;
				cloudShells.z = radius;
				cloudShells.w = 2.0f / thickness;
			}

			/*
			var lights = SgtLight.Find(-1, transform.position);

			if (lights[0].CachedLight.type == LightType.Directional)
			{
				RenderShadow(lights[0].transform.forward);
			}
			else
			{
				RenderShadow(lights[0].transform.position - transform.position);
			}
			*/
		}

		public override void CalculateSortDistance(Vector3 worldPoint)
		{
			sortDistance = Vector3.Distance(worldPoint, transform.position);
		}

		public override void RenderWaterBuffers(SgtVolumeManager manager, Camera finalCamera, int frame, Vector2Int renderSize)
		{
		}

		public override void RenderBuffers(SgtVolumeManager manager, Camera finalCamera, int frame, Vector2Int renderSize)
		{
			if (material != null)
			{
				if (sky != null)
				{
					sky.ApplySettings(properties, finalCamera);

					properties.SetMatrix(_SGT_LightRotation, sky.transform.localToWorldMatrix * transform.worldToLocalMatrix);
				}
				else
				{
					CwHelper.SetTempMaterial(properties);

					// Write lights and shadows
					var mask   = 1 << gameObject.layer;
					var lights = SgtLight.Find(mask, transform.position);

					SgtLight.FilterOut(transform.position);
					SgtLight.Write(transform.position, 1.0f, transform, null, SgtLight.MAX_LIGHTS);

					properties.SetMatrix(_SGT_LightRotation, Matrix4x4.identity);
				}

				if (shape != null)
				{
					var matrix = Matrix4x4.TRS(transform.localPosition, transform.localRotation, transform.localScale);

					properties.SetTexture(_SGT_Shape, shape);
					properties.SetVector(_SGT_ShapeSize, new Vector4(shape.width, shape.height, 0.0f, 0.0f));
					properties.SetVector(_SGT_CloudShells, cloudShells);
					properties.SetVector(_SGT_CloudSize, new Vector4(transform.localScale.x, transform.localScale.y, transform.lossyScale.z, thickness));
					properties.SetMatrix(_SGT_World2Sky, sky.transform.worldToLocalMatrix);
					properties.SetMatrix(_SGT_Sky2Cloud, matrix.inverse);
					properties.SetMatrix(_SGT_Cloud2Sky, matrix);
				}

				SgtVolumeCamera.AddDrawMesh(cubeMesh, 0, transform.localToWorldMatrix, material, 0, properties);
			}
		}

		/*
		private void RenderShadow(Vector3 lightDirection)
		{
			if (generatedShadowTexture != null && shadowResolution <= 0)
			{
				DestroyImmediate(generatedShadowTexture);
			}

			if (shadowResolution > 0)
			{
				if (generatedShadowTexture == null)
				{
					var desc = new RenderTextureDescriptor(shadowResolution, shadowResolution, RenderTextureFormat.ARGBFloat, 0, 0); desc.sRGB = false;

					generatedShadowTexture = new RenderTexture(desc);
				}
				else if (generatedShadowTexture.width != shadowResolution || generatedShadowTexture.height != shadowResolution)
				{
					generatedShadowTexture.Release();

					generatedShadowTexture.width  = shadowResolution;
					generatedShadowTexture.height = shadowResolution;

					generatedShadowTexture.Create();
				}

				var shadowTemp = RenderTexture.GetTemporary(generatedShadowTexture.descriptor);

				var vm = BuildViewMatrix(lightDirection);
				var pm = BuildOrthoMatrix(1000.0f, 2.0f);
				
				Shader.SetGlobalMatrix("_SGT_ShadowV", vm.inverse);
				Shader.SetGlobalMatrix("_SGT_ShadowIV", vm);
				Shader.SetGlobalMatrix("_SGT_ShadowVP", pm * vm);
				Shader.SetGlobalTexture("_SGT_ShadowTemp", shadowTemp);
				Shader.SetGlobalTexture("_SGT_ShadowTex", generatedShadowTexture);
				Shader.SetGlobalFloat("_SGT_ShadowDensity", ShadowDensity);
				//Shader.SetVector("_SGT_ShadowData", new Vector4(ShadowDensity, ShadowStrength, ShadowBias, ShadowRange));
				Shader.SetGlobalVector("_SGT_ShadowSize", new Vector4(shadowTemp.width, shadowTemp.height, 1.0f / shadowTemp.width, 1.0f / shadowTemp.height));

				Shader.SetGlobalTexture(_SGT_Shape, shape);
				Shader.SetGlobalVector(_SGT_ShapeSize, new Vector4(shape.width, shape.height, 0.0f, 0.0f));

				//Graphics.SetRenderTarget(generatedShadowTexture.colorBuffer, generatedShadowTexture.depthBuffer);
				Graphics.SetRenderTarget(shadowTemp.colorBuffer, shadowTemp.depthBuffer);

				if (material.SetPass(1) == true)
				{
					Graphics.DrawMeshNow(quadMesh, Matrix4x4.identity, 0);
				}

				Graphics.SetRenderTarget(generatedShadowTexture.colorBuffer, generatedShadowTexture.depthBuffer);

				if (material.SetPass(2) == true)
				{
					Graphics.DrawMeshNow(quadMesh, Matrix4x4.identity, 0);
				}

				RenderTexture.ReleaseTemporary(shadowTemp);
			}
		}
		*/

		Matrix4x4 BuildOrthoMatrix(float depth, float extent)
		{
			return Matrix4x4.Ortho(-extent, extent, -extent, extent, -depth, depth);
		}

		Matrix4x4 BuildViewMatrix(Vector3 direction)
		{
			direction = transform.InverseTransformDirection(direction).normalized;

			var rot = Quaternion.FromToRotation(direction, Vector3.forward);

			return Matrix4x4.TRS(Vector3.zero, rot, Vector3.one * 1.0f);
		}

#if UNITY_EDITOR
		protected virtual void OnDrawGizmosSelected()
		{
			if (isActiveAndEnabled == true)
			{
				Gizmos.matrix = transform.localToWorldMatrix;
				Gizmos.DrawWireCube(Vector3.zero, Vector3.one);
			}
		}
#endif
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Cloud
{
	using UnityEditor;

	[CanEditMultipleObjects]
	[CustomEditor(typeof(SgtCloudTile))]
	public class SgtCloudTile_Editor : CwEditor
	{
		protected override void OnInspector()
		{
			SgtCloudTile tgt; SgtCloudTile[] tgts; GetTargets(out tgt, out tgts);

			BeginError(Any(tgts, t => t.Material == null));
				Draw("material", "The Material used to render the cloud.\n\nNOTE: This must use the <b>SGT / CloudTile</b> shader.");
			EndError();
			BeginError(Any(tgts, t => t.Shape == null));
				Draw("shape", "The shape of this cloud.\n\nNOTE: Only the red channel is used.");
			EndError();

			Separator();

			Draw("size", "The size of the cloud in local space.");
			Draw("thickness", "The thickness of the cloud in local space.");
			Draw("altitude", "The altitude of the cloud in local space.");
			BeginError(Any(tgts, t => t.Sky == null));
				Draw("sky", "If you want atmospheric effects to apply to this cloud, drag and drop it into here.");
			EndError();

			Separator();

			Draw("shadowResolution", "The resolution of the cloud shadow map.");
			Draw("shadowDensity", "The density of the cloud shadow map.");
			Draw("shadowOffset", "The offset of the cloud shadow map.");

			Separator();

			BeginDisabled();
				EditorGUILayout.ObjectField("Generated Shadow Texture", tgt.GeneratedShadowTexture, typeof(RenderTexture), true);
			EndDisabled();
		}
	}
}
#endif
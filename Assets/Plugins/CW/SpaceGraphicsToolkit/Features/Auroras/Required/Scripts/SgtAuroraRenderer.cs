using UnityEngine;
using CW.Common;
using SpaceGraphicsToolkit.Volumetrics;

namespace SpaceGraphicsToolkit.Aurora
{
	/// <summary>Renders volumetric planetary auroras using raymarching and smooth planetary limb occlusion.</summary>
	[ExecuteInEditMode]
	[AddComponentMenu("Space Graphics Toolkit/SGT Aurora Renderer")]
	public class SgtAuroraRenderer : SgtVolumeRenderer
	{
		/// <summary>The radius of the planet in local space.</summary>
		public float PlanetRadius { set { planetRadius = value; } get { return planetRadius; } } [SerializeField] private float planetRadius = 780.0f;

		/// <summary>How far down from the outer Radius toward PlanetRadius the aurora curtains extend [0..1].</summary>
		public float AuroraThickness { set { auroraThickness = Mathf.Clamp01(value); } get { return auroraThickness; } } [SerializeField] [Range(0f, 1f)] private float auroraThickness = 0.75f;

		/// <summary>The speed at which the aurora curtains and rays undulate over time.</summary>
		public float AnimationSpeed { set { animationSpeed = value; } get { return animationSpeed; } } [SerializeField] private float animationSpeed = 0.5f;

		[System.NonSerialized] private float animationOffset;

		private static readonly int _SGT_PlanetRadius = Shader.PropertyToID("_SGT_PlanetRadius");
		private static readonly int _SGT_AuroraHeight = Shader.PropertyToID("_SGT_AuroraHeight");

		public static SgtAuroraRenderer Create(int layer = 0, Transform parent = null)
		{
			return Create(layer, parent, Vector3.zero, Quaternion.identity, Vector3.one);
		}

		public static SgtAuroraRenderer Create(int layer, Transform parent, Vector3 localPosition, Quaternion localRotation, Vector3 localScale)
		{
			return CwHelper.CreateGameObject("Aurora", layer, parent, localPosition, localRotation, localScale).AddComponent<SgtAuroraRenderer>();
		}

		/// <summary>Writes randomized base, lower fringe, and upper ray color settings directly to the material.</summary>
		public void RandomizeColors()
		{
			var mat = SettingsMaterial;
			if (mat == null) return;

			var baseHue  = Random.value;
			var lowerHue = Mathf.Repeat(baseHue + Random.Range(-0.28f, 0.28f), 1.0f);
			var upperHue = Mathf.Repeat(baseHue + Random.Range(0.25f, 0.65f), 1.0f);

			var baseColor  = Color.HSVToRGB(baseHue,  Random.Range(0.70f, 0.95f), 1.0f);
			var lowerColor = Color.HSVToRGB(lowerHue, Random.Range(0.75f, 1.00f), 1.0f);
			var upperColor = Color.HSVToRGB(upperHue, Random.Range(0.75f, 1.00f), 1.0f);

			mat.SetColor("_SGT_Color",       baseColor);
			mat.SetColor("_SGT_LowerColor",  lowerColor);
			mat.SetFloat("_SGT_LowerTint",   Random.Range(0.45f, 0.90f));
			mat.SetFloat("_SGT_LowerHeight", Random.Range(0.12f, 0.35f));
			mat.SetColor("_SGT_UpperColor",  upperColor);
			mat.SetFloat("_SGT_UpperTint",   Random.Range(0.50f, 0.95f));
			mat.SetFloat("_SGT_UpperHeight", Random.Range(0.35f, 0.75f));
		}

		protected override void UpdateMaterialSettings(Material mat)
		{
			base.UpdateMaterialSettings(mat);

			if (mat != null)
			{
				var safeRadius       = Mathf.Max(Radius, 0.0001f);
				var normPlanetRadius = Mathf.Clamp01(planetRadius / safeRadius);
				var maxThickness     = Mathf.Max(0.0f, 1.0f - normPlanetRadius);
				var normAuroraHeight = maxThickness * Mathf.Clamp01(auroraThickness);

				mat.SetFloat(_SGT_PlanetRadius, normPlanetRadius);
				mat.SetFloat(_SGT_AuroraHeight, normAuroraHeight);
			}
		}

		protected override Vector4 GetAnimationData()
		{
			var dt = Application.isPlaying ? Time.deltaTime : 0f;

			animationOffset += animationSpeed * dt;

			return new Vector4(Mathf.Sin(animationOffset), Mathf.Cos(animationOffset), animationOffset, Time.time);
		}

#if UNITY_EDITOR
		protected override void OnDrawGizmosSelected()
		{
			base.OnDrawGizmosSelected();

			Gizmos.matrix = Matrix4x4.Scale(Size) * transform.localToWorldMatrix;

			// Planet surface radius
			var clampedPlanetR = Mathf.Clamp(planetRadius, 0f, Radius);
			Gizmos.color       = new Color(0.3f, 0.8f, 1.0f, 0.5f);
			Gizmos.DrawWireSphere(Vector3.zero, clampedPlanetR);

			// Aurora bottom edge radius (pulled down from outer Radius by AuroraThickness)
			var bottomR  = Mathf.Lerp(Radius, clampedPlanetR, Mathf.Clamp01(auroraThickness));
			Gizmos.color = new Color(0.2f, 1.0f, 0.5f, 0.35f);
			Gizmos.DrawWireSphere(Vector3.zero, bottomR);
		}

		protected virtual void Reset()
		{
			StepCount = 32;
			Downscale = 3;
		}
#endif
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Aurora
{
	using UnityEditor;

	[CanEditMultipleObjects]
	[CustomEditor(typeof(SgtAuroraRenderer))]
	public class SgtAuroraRenderer_Editor : SgtVolumeRenderer_Editor
	{
		protected override void OnInspector()
		{
			SgtAuroraRenderer tgt; SgtAuroraRenderer[] tgts; GetTargets(out tgt, out tgts);

			BeginError(Any(tgts, t => t.PlanetRadius < 0f || t.PlanetRadius >= t.Radius));
				Draw("planetRadius", "The radius of the planet in local space.");
			EndError();
			Draw("auroraThickness", "How far down from the outer Radius toward PlanetRadius the aurora curtains extend [0..1].");
			Draw("animationSpeed", "The speed at which the aurora curtains and rays undulate over time.");

			Separator();

			base.OnInspector();

			if (All(tgts, t => t.SettingsMaterial != null))
			{
				Separator();

				if (Button("Randomize Aurora Colors") == true)
				{
					Each(tgts, t =>
					{
						Undo.RecordObject(t.SettingsMaterial, "Randomize Aurora Colors");
						t.RandomizeColors();
						EditorUtility.SetDirty(t.SettingsMaterial);
					});
				}

				if (Button("Randomize Polar Coverage & Shape") == true)
				{
					Each(tgts, t => RandomizeShape(t));
				}

				Separator();

				if (Button("Duplicate Settings Material") == true)
				{
					Each(tgts, t => DuplicateSettingsMaterial(t));
				}
			}
		}

		private static void RandomizeShape(SgtAuroraRenderer instance)
		{
			var mat = instance.SettingsMaterial;
			if (mat == null) return;

			Undo.RecordObject(instance, "Randomize Aurora Shape");
			Undo.RecordObject(mat, "Randomize Aurora Shape");

			// Skew toward tighter polar ovals (lower coverage values sit closer to the poles)
			var baseCov = Mathf.Lerp(0.15f, 0.45f, Random.value * Random.value);

			mat.SetFloat("_SGT_NorthCoverage", Mathf.Clamp01(baseCov + Random.Range(-0.06f, 0.06f)));
			mat.SetFloat("_SGT_SouthCoverage", Mathf.Clamp01(baseCov + Random.Range(-0.06f, 0.06f)));
			mat.SetFloat("_SGT_RingThickness", Random.Range(0.04f, 0.13f));
			mat.SetFloat("_SGT_RibbonWarp",    Random.Range(0.35f, 1.15f));
			mat.SetFloat("_SGT_RaySharpness",  Random.Range(0.55f, 0.90f));

			instance.AuroraThickness = Random.Range(0.45f, 0.85f);

			EditorUtility.SetDirty(instance);
			EditorUtility.SetDirty(mat);
		}

		private static void DuplicateSettingsMaterial(SgtAuroraRenderer instance)
		{
			var mat = instance.SettingsMaterial;
			if (mat == null) return;

			var path = AssetDatabase.GetAssetPath(mat);
			if (string.IsNullOrEmpty(path)) return;

			var copyPath = AssetDatabase.GenerateUniqueAssetPath(System.IO.Path.Combine(System.IO.Path.GetDirectoryName(path), instance.name + ".mat"));

			if (AssetDatabase.CopyAsset(path, copyPath))
			{
				instance.SettingsMaterial = AssetDatabase.LoadAssetAtPath<Material>(copyPath);
				EditorUtility.SetDirty(instance);
				Debug.Log("Duplicated material to: " + copyPath, instance.SettingsMaterial);
			}
		}
	}
}
#endif
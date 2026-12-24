using UnityEngine;
using System.Collections.Generic;
using System.Linq;
using System;

namespace SpaceGraphicsToolkit.Landscape
{
	public class SgtLandscapeCrossImpostorBuilder : ScriptableObject
	{
		public GameObject SourcePrefab { set { sourcePrefab = value; } get { return sourcePrefab; } } [SerializeField] private GameObject sourcePrefab;
		public Material Material { set { material = value; } get { return material; } } [SerializeField] private Material material;
		public Mesh BakedMesh { set { bakedMesh = value; } get { return bakedMesh; } } [SerializeField] private Mesh bakedMesh;
		public int MaxFrameSize { set { maxFrameSize = value; } get { return maxFrameSize; } } [SerializeField] private int maxFrameSize = 512;
		public int FramePadding { set { framePadding = value; } get { return framePadding; } } [SerializeField] private int framePadding = 4;

		public Vector3 BakedOffset;
		public Vector3 BakedExtents;
		[HideInInspector] public Vector4[] FrameUVRects = new Vector4[6];
		[HideInInspector] public int AtlasWidth;
		[HideInInspector] public int AtlasHeight;
		[HideInInspector] public Vector2Int[] AxisFrameSizes = new Vector2Int[3];
		[HideInInspector] public Vector2[] AxisWorldHalfSizes = new Vector2[3];
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Landscape
{
	using UnityEditor;
	using CW.Common;

	[CustomEditor(typeof(SgtLandscapeCrossImpostorBuilder))]
	public class SgtLandscapeCrossImpostorBuilder_Editor : CwEditor
	{
		private static readonly Vector3[] ViewDirs = { Vector3.right, Vector3.left, Vector3.up, Vector3.down, Vector3.forward, Vector3.back };
		private static readonly Vector3[] ViewUps = { Vector3.up, Vector3.up, Vector3.forward, Vector3.forward, Vector3.up, Vector3.up };

		private static readonly (string suffix, string texProp, bool isNormal, bool isSRGB, bool alphaIsT)[] Channels =
		{
			("_Albedo.png",   "_MainTex",          false, true,  true),
			("_Normal.png",   "_BumpMap",          true,  false, false),
			("_Depth.png",    "_DepthMap",         false, false, false),
			("_Metallic.png", "_MetallicGlossMap", false, false, false),
			("_Emission.png", "_EmissionMap",      false, true,  false),
		};

		[MenuItem("Assets/Create/CW/Space Graphics Toolkit/Cross Impostor Builder")]
		private static void CreateAsset()
		{
			var path = Selection.assetGUIDs.Length > 0 ? AssetDatabase.GUIDToAssetPath(Selection.assetGUIDs[0]) : null;
			CreateImpostorAsset(!string.IsNullOrEmpty(path) ? AssetDatabase.LoadAssetAtPath<GameObject>(path) : null, path);
		}

		public static SgtLandscapeCrossImpostorBuilder CreateImpostorAsset(GameObject prefab, string path)
		{
			var asset = CreateInstance<SgtLandscapeCrossImpostorBuilder>();
			var name  = "CrossImpostor";

			if (string.IsNullOrEmpty(path) || path.StartsWith("Library/", StringComparison.InvariantCultureIgnoreCase))
				path = "Assets";
			else if (!AssetDatabase.IsValidFolder(path))
				path = System.IO.Path.GetDirectoryName(path);

			if (prefab != null)
			{
				name = prefab.name + "_" + name;
				asset.SourcePrefab = prefab;
			}

			AssetDatabase.CreateAsset(asset, AssetDatabase.GenerateUniqueAssetPath($"{path}/{name}.asset"));
			AssetDatabase.SaveAssets();
			AssetDatabase.Refresh();
			EditorUtility.FocusProjectWindow();
			EditorGUIUtility.PingObject(asset);
			return asset;
		}

		protected override void OnInspector()
		{
			var data = (SgtLandscapeCrossImpostorBuilder)target;

			BeginError(data.SourcePrefab == null);
				Draw("sourcePrefab", "The prefab that will be baked.");
			EndError();

			using (new EditorGUI.DisabledScope(true))
			{
				Draw("material", "The material used by the generated mesh.");
				Draw("bakedMesh", "The baked mesh asset.");
			}

			Draw("maxFrameSize", "The maximum size of a single view frame in pixels.");
			Draw("framePadding", "The number of padding pixels around each frame in the atlas.");

			if (data.BakedExtents.sqrMagnitude > 0f)
			{
				Separator();
				EditorGUILayout.LabelField("Bake Results", EditorStyles.boldLabel);
				using (new EditorGUI.DisabledScope(true))
				{
					EditorGUILayout.Vector3Field("Extents", data.BakedExtents);
					EditorGUILayout.Vector3Field("Offset", data.BakedOffset);
					EditorGUILayout.LabelField($"Atlas: {data.AtlasWidth}x{data.AtlasHeight}");
				}
			}

			Separator();
			using (new EditorGUI.DisabledScope(data.SourcePrefab == null))
			{
				if (GUILayout.Button("Bake")) Bake(data);
			}
		}

		public static void Bake(SgtLandscapeCrossImpostorBuilder data)
		{
			var go = (GameObject)PrefabUtility.InstantiatePrefab(data.SourcePrefab);
			if (go == null) return;

			try
			{
				EditorUtility.DisplayProgressBar("Baking Landscape Impostor", data.SourcePrefab.name, 0);
				Capture(go.transform, data);
			}
			catch (Exception e) { Debug.LogException(e); }
			finally
			{
				EditorUtility.ClearProgressBar();
				DestroyImmediate(go);
			}
		}

		private static Bounds ComputeBounds(Transform root)
		{
			var bounds = new Bounds(root.position, Vector3.zero);
			foreach (var mr in root.GetComponentsInChildren<MeshRenderer>())
			{
				if (!mr.enabled) continue;
				var mf = mr.GetComponent<MeshFilter>();
				if (mf != null && mf.sharedMesh != null)
					foreach (var v in mf.sharedMesh.vertices)
						bounds.Encapsulate(mf.transform.localToWorldMatrix.MultiplyPoint3x4(v));
			}
			return bounds;
		}

		private static void Dilate(Color32[] px, bool[] mask, int w, int h, int iters)
		{
			var filled = (bool[])mask.Clone();
			var queue  = new Queue<int>();
			for (var i = 0; i < px.Length; i++) if (mask[i]) queue.Enqueue(i);

			int[] off = { -1, 1, -w, w };
			for (var iter = 0; iter < iters && queue.Count > 0; iter++)
			{
				for (int q = 0, count = queue.Count; q < count; q++)
				{
					int i = queue.Dequeue(), x = i % w, y = i / w;
					for (var d = 0; d < 4; d++)
					{
						if ((d == 0 && x == 0) || (d == 1 && x == w - 1) || (d == 2 && y == 0) || (d == 3 && y == h - 1)) continue;
						var ni = i + off[d];
						if (filled[ni]) continue;
						filled[ni] = true;
						px[ni] = px[i];
						queue.Enqueue(ni);
					}
				}
			}
		}

		private static RenderTexture TempRT(int w, int h, int depth)
		{
			return RenderTexture.GetTemporary(w, h, depth, RenderTextureFormat.ARGB32, RenderTextureReadWrite.Linear);
		}

		private static Texture2D ReadRT(RenderTexture rt, RectInt rect, bool isLinear = true)
		{
			var old = RenderTexture.active;
			var tex = new Texture2D(rect.width, rect.height, TextureFormat.ARGB32, false, isLinear);
			RenderTexture.active = rt;
			tex.ReadPixels(new Rect(rect.x, rect.y, rect.width, rect.height), 0, 0);
			tex.Apply();
			RenderTexture.active = old;
			return tex;
		}

		private static Texture2D CropAndDownsample(Texture2D src, Texture2D albedoSrc, RectInt crop, int dstW, int dstH, Material bakeMat, int bakeMode)
		{
			RenderTexture srcRT = TempRT(src.width, src.height, 0), albRT = TempRT(albedoSrc.width, albedoSrc.height, 0), dstRT = TempRT(dstW, dstH, 0);
			Graphics.Blit(src, srcRT);
			Graphics.Blit(albedoSrc, albRT);

			Texture2D croppedSrc = ReadRT(srcRT, crop), croppedAlb = ReadRT(albRT, crop);

			bakeMat.SetFloat("_BakeMode", bakeMode);
			bakeMat.SetVector("_HighResSize", new Vector2(crop.width, crop.height));
			bakeMat.SetFloat("_SuperSize", Mathf.Max(1f, (float)crop.width / dstW));
			bakeMat.SetTexture("_AlbedoTex", croppedAlb);
			Graphics.Blit(croppedSrc, dstRT, bakeMat, 1);

			var result = ReadRT(dstRT, new RectInt(0, 0, dstW, dstH));

			RenderTexture.ReleaseTemporary(srcRT);
			RenderTexture.ReleaseTemporary(albRT);
			RenderTexture.ReleaseTemporary(dstRT);
			DestroyImmediate(croppedSrc);
			DestroyImmediate(croppedAlb);
			return result;
		}

		private static void BuildMesh(SgtLandscapeCrossImpostorBuilder data, Mesh mesh)
		{
			var verts    = new List<Vector3>();
			var normals  = new List<Vector3>();
			var tangents = new List<Vector4>();
			var uv0      = new List<Vector2>();
			var uv1      = new List<Vector2>();
			var tris     = new List<int>();

			for (var vi = 0; vi < 6; vi++)
			{
				Vector2 wh     = data.AxisWorldHalfSizes[vi / 2];
				Vector4 uvR    = data.FrameUVRects[vi];
				var     camRot = Quaternion.LookRotation(-ViewDirs[vi], ViewUps[vi]);
				Vector3 right  = camRot * Vector3.right;
				Vector3 up     = camRot * Vector3.up;
				Vector3 r      = right * wh.x;
				Vector3 u      = up * wh.y;
				Vector3 c      = data.BakedOffset;
				var     b      = verts.Count;

				// Ensure cross(normal, tangent) * w == +up so texture +V maps to world +up
				float   w   = Vector3.Dot(Vector3.Cross(ViewDirs[vi], right), up) >= 0f ? 1f : -1f;
				Vector4 tan = new Vector4(right.x, right.y, right.z, w);

				verts.AddRange(new[] { c - r - u, c + r - u, c + r + u, c - r + u });
				normals.AddRange(Enumerable.Repeat(ViewDirs[vi], 4));
				tangents.AddRange(Enumerable.Repeat(tan, 4));
				uv1.AddRange(Enumerable.Repeat(new Vector2((vi + 0.5f) / 6f, 0), 4));
				uv0.AddRange(new[]
				{
					new Vector2(uvR.x, uvR.y),
					new Vector2(uvR.x + uvR.z, uvR.y),
					new Vector2(uvR.x + uvR.z, uvR.y + uvR.w),
					new Vector2(uvR.x, uvR.y + uvR.w)
				});
				tris.AddRange(new[] { b, b + 2, b + 1, b, b + 3, b + 2 });
			}

			mesh.Clear();
			mesh.SetVertices(verts);
			mesh.SetNormals(normals);
			mesh.SetTangents(tangents);
			mesh.SetUVs(0, uv0);
			mesh.SetUVs(1, uv1);
			mesh.SetTriangles(tris, 0);
			mesh.RecalculateBounds();
		}

		private static RectInt FindTrimRect(Color32[] px, int size)
		{
			int minX = size, maxX = 0, minY = size, maxY = 0;
			var found = false;
			for (var p = 0; p < px.Length; p++)
			{
				if (px[p].a == 0) continue;
				int x = p % size, y = p / size;
				minX = Mathf.Min(minX, x); maxX = Mathf.Max(maxX, x);
				minY = Mathf.Min(minY, y); maxY = Mathf.Max(maxY, y);
				found = true;
			}
			if (!found) return new RectInt(0, 0, size, size);
			minX = Mathf.Max(0, minX - 2); maxX = Mathf.Min(size - 1, maxX + 2);
			minY = Mathf.Max(0, minY - 2); maxY = Mathf.Min(size - 1, maxY + 2);
			return new RectInt(minX, minY, maxX - minX + 1, maxY - minY + 1);
		}

		private static readonly string[] AlbedoTexNames      = { "_MainTex", "_BaseMap", "_BaseColorMap", "_AlbedoMap", "_Albedo", "_DiffuseMap", "_Diffuse" };
		private static readonly string[] NormalTexNames      = { "_BumpMap", "_NormalMap", "_NormalMapOS", "_DetailNormalMap", "_NormalTex" };
		private static readonly string[] MetallicTexNames    = { "_MetallicGlossMap", "_MaskMap", "_MetallicMap", "_SpecGlossMap", "_MetallicSmoothnessMap" };
		private static readonly string[] EmissionTexNames    = { "_EmissionMap", "_EmissiveMap", "_EmissiveColorMap", "_EmissionTex" };
		private static readonly string[] AlphaCutoffNames    = { "_Cutoff", "_AlphaCutoff", "_AlphaClip", "_AlphaClipThreshold" };
		private static readonly string[] MetallicFloatNames  = { "_Metallic" };
		private static readonly string[] SmoothnessFloatNames= { "_GlossMapScale", "_Glossiness", "_Smoothness" };
		private static readonly string[] NormalFloatNames    = { "_BumpScale", "_NormalScale" };

		private static readonly int _BakeModeID      = Shader.PropertyToID("_BakeMode");
		private static readonly int _NearClipID      = Shader.PropertyToID("_NearClip");
		private static readonly int _FarClipID       = Shader.PropertyToID("_FarClip");
		private static readonly int _AlbedoTexID     = Shader.PropertyToID("_AlbedoTex");
		private static readonly int _BakeTexID       = Shader.PropertyToID("_BakeTex");
		private static readonly int _HasMetallicTexID= Shader.PropertyToID("_HasMetallicTex");
		private static readonly int _MetallicID      = Shader.PropertyToID("_Metallic");
		private static readonly int _SmoothnessID    = Shader.PropertyToID("_Smoothness");
		private static readonly int _NormalScaleID   = Shader.PropertyToID("_NormalScale");
		private static readonly int _SnowWrapID      = Shader.PropertyToID("_SnowWrap");
		private static readonly int _IsSgtStaticID   = Shader.PropertyToID("_IsSgtStatic");
		private static readonly int _UseAlphaCutoutID= Shader.PropertyToID("_UseAlphaCutout");
		private static readonly int _AlphaCutoffID   = Shader.PropertyToID("_AlphaCutoff");

		private static void RenderMeshesWithBakeMat(UnityEngine.Rendering.CommandBuffer cmd, List<MeshRenderInfo> meshes,
			Material bakeMat, int bakeMode, float nearClip, float farClip)
		{
			foreach (var mri in meshes)
			{
				for (int sub = 0; sub < mri.mesh.subMeshCount; sub++)
				{
					var srcMat      = sub < mri.materials.Length ? mri.materials[sub] : null;
					var albedoTex   = FindTexture(srcMat, AlbedoTexNames, Texture2D.whiteTexture);
					var isSgtStatic = srcMat != null && srcMat.HasProperty("_SGT_SnowWrap");
					Texture metallicTex = bakeMode == 3 ? FindTexture(srcMat, MetallicTexNames, null) : null;
					Texture bakeTex = bakeMode switch
					{
						0 => albedoTex,
						1 => FindTexture(srcMat, NormalTexNames, Texture2D.normalTexture),
						3 => metallicTex != null ? metallicTex : Texture2D.whiteTexture,
						4 => FindTexture(srcMat, EmissionTexNames, Texture2D.whiteTexture),
						_ => null
					};

					var mpb = new MaterialPropertyBlock();
					mpb.SetFloat(_BakeModeID, bakeMode);
					mpb.SetFloat(_NearClipID, nearClip);
					mpb.SetFloat(_FarClipID, farClip);
					mpb.SetTexture(_AlbedoTexID, albedoTex);
					if (bakeTex != null) mpb.SetTexture(_BakeTexID, bakeTex);
					mpb.SetFloat(_HasMetallicTexID, metallicTex != null ? 1f : 0f);
					mpb.SetFloat(_MetallicID, FindFloat(srcMat, MetallicFloatNames, 0.0f));
					mpb.SetFloat(_SmoothnessID, FindFloat(srcMat, SmoothnessFloatNames, 0.5f));
					mpb.SetFloat(_NormalScaleID, FindFloat(srcMat, NormalFloatNames, 1.0f));
					mpb.SetFloat(_SnowWrapID, srcMat != null && srcMat.HasProperty("_SGT_SnowWrap") ? srcMat.GetFloat("_SGT_SnowWrap") : 0.0f);
					mpb.SetFloat(_IsSgtStaticID, isSgtStatic ? 1f : 0f);
					mpb.SetFloat(_UseAlphaCutoutID, (srcMat != null && IsAlphaCutout(srcMat, albedoTex)) ? 1f : 0f);
					mpb.SetFloat(_AlphaCutoffID, srcMat != null ? FindAlphaCutoff(srcMat) : 0.5f);

					cmd.DrawMesh(mri.mesh, mri.transform, bakeMat, sub, 0, mpb);
				}
			}
		}

		private static Texture FindTexture(Material mat, string[] candidates, Texture defaultValue)
		{
			if (mat == null || mat.shader == null) return defaultValue;
			foreach (var name in candidates)
			{
				int idx = mat.shader.FindPropertyIndex(name);
				if (idx >= 0 && mat.shader.GetPropertyType(idx) == UnityEngine.Rendering.ShaderPropertyType.Texture)
					try { var tex = mat.GetTexture(name); if (tex != null) return tex; } catch { }
			}
			return defaultValue;
		}

		private static float FindFloat(Material mat, string[] candidates, float defaultValue)
		{
			if (mat == null || mat.shader == null) return defaultValue;
			foreach (var name in candidates)
			{
				var idx = mat.shader.FindPropertyIndex(name);
				if (idx >= 0 && (mat.shader.GetPropertyType(idx) == UnityEngine.Rendering.ShaderPropertyType.Float ||
								 mat.shader.GetPropertyType(idx) == UnityEngine.Rendering.ShaderPropertyType.Range))
					try { return mat.GetFloat(name); } catch { }
			}
			return defaultValue;
		}

		private static float FindAlphaCutoff(Material mat)
		{
			return AlphaCutoffNames.Where(mat.HasProperty).Select(mat.GetFloat).DefaultIfEmpty(0.5f).First();
		}

		private static bool IsAlphaCutout(Material mat, Texture albedoTex)
		{
			return mat.IsKeywordEnabled("_ALPHATEST_ON") || mat.IsKeywordEnabled("_ALPHA_CUTOUT") ||
				   (mat.HasProperty("_AlphaClip") && mat.GetFloat("_AlphaClip") > 0.5f) ||
				   (mat.HasProperty("_Mode") && Mathf.Approximately(mat.GetFloat("_Mode"), 1f)) ||
				   (mat.renderQueue >= 2450 && mat.renderQueue < 3000) ||
				   (albedoTex is Texture2D tex2D && tex2D.alphaIsTransparency);
		}

		private struct MeshRenderInfo { public Mesh mesh; public Matrix4x4 transform; public Material[] materials; }

		private static List<MeshRenderInfo> GatherMeshes(Transform root)
		{
			var result = new List<MeshRenderInfo>();
			foreach (var mf in root.GetComponentsInChildren<MeshFilter>(false))
			{
				var mr = mf.GetComponent<MeshRenderer>();
				if (mr != null && mr.enabled && mf.sharedMesh != null)
					result.Add(new MeshRenderInfo { mesh = mf.sharedMesh, transform = mf.transform.localToWorldMatrix, materials = mr.sharedMaterials });
			}
			foreach (var smr in root.GetComponentsInChildren<SkinnedMeshRenderer>(false))
			{
				if (!smr.enabled) continue;
				var bakedMesh = new Mesh(); smr.BakeMesh(bakedMesh);
				result.Add(new MeshRenderInfo { mesh = bakedMesh, transform = smr.transform.localToWorldMatrix, materials = smr.sharedMaterials });
			}
			return result;
		}

		private static Texture2D RenderTex(RenderTexture rt, int size, Matrix4x4 view, Matrix4x4 proj, List<MeshRenderInfo> meshes, Material mat, int mode, float near, float far)
		{
			using var cmd = new UnityEngine.Rendering.CommandBuffer { name = "BakeImpostor" };
			cmd.SetRenderTarget(rt);
			cmd.SetViewport(new Rect(0, 0, size, size));
			cmd.ClearRenderTarget(true, true, Color.clear);
			cmd.SetViewProjectionMatrices(view, proj);
			RenderMeshesWithBakeMat(cmd, meshes, mat, mode, near, far);
			Graphics.ExecuteCommandBuffer(cmd);
			return ReadRT(rt, new RectInt(0, 0, size, size));
		}

		private static void Capture(Transform root, SgtLandscapeCrossImpostorBuilder data)
		{
			var bakeShader = Shader.Find("Hidden/SgtLandscape_BakePass");
			if (bakeShader == null) { Debug.LogError("Missing Hidden/SgtLandscape_BakePass shader."); return; }

			var bakeMat   = new Material(bakeShader);
			var maxFS     = data.MaxFrameSize;
			var padding   = Mathf.Max(0, data.FramePadding);
			var origScale = root.localScale;
			root.localScale = Vector3.one;

			var bounds  = ComputeBounds(root);
			var extents = bounds.extents;
			var offset  = bounds.center - root.position;

			if (extents.magnitude < 0.0001f) { root.localScale = origScale; DestroyImmediate(bakeMat); return; }

			var renderSize  = maxFS * 4;
			var isLinear    = QualitySettings.activeColorSpace == ColorSpace.Linear;
			var superRT     = TempRT(renderSize, renderSize, 32);
			var meshes      = GatherMeshes(root);
			var center      = root.position + offset;
			var captures    = new Texture2D[5, 6];
			var trimRects   = new RectInt[6];
			var orthoSize   = Mathf.Max(extents.x, Mathf.Max(extents.y, extents.z));
			var weatherMode = 0;

			foreach (var mri in meshes)
				foreach (var srcMat in mri.materials)
					if (srcMat != null && srcMat.HasProperty("_SGT_Weather"))
						weatherMode |= Mathf.Clamp(Mathf.RoundToInt(srcMat.GetFloat("_SGT_Weather")), 0, 3);

			for (var vi = 0; vi < 6; vi++)
			{
				var camDist = extents[vi / 2] * 2f;
				var farClip = camDist * 2f;
				var viewMatrix = Matrix4x4.TRS(center + ViewDirs[vi] * camDist, Quaternion.LookRotation(-ViewDirs[vi], ViewUps[vi]), Vector3.one).inverse;
				viewMatrix.m20 = -viewMatrix.m20; viewMatrix.m21 = -viewMatrix.m21; viewMatrix.m22 = -viewMatrix.m22; viewMatrix.m23 = -viewMatrix.m23;
				var projMatrix = Matrix4x4.Ortho(-orthoSize, orthoSize, -orthoSize, orthoSize, 0f, farClip);

				for (var c = 0; c < 5; c++)
					captures[c, vi] = RenderTex(superRT, renderSize, viewMatrix, projMatrix, meshes, bakeMat, c, 0f, farClip);

				trimRects[vi] = FindTrimRect(captures[0, vi].GetPixels32(), renderSize);
			}

			RenderTexture.active = null;
			RenderTexture.ReleaseTemporary(superRT);
			foreach (var mri in meshes) if (!AssetDatabase.Contains(mri.mesh)) DestroyImmediate(mri.mesh);
			root.localScale = origScale;

			var axisTrims     = new RectInt[3];
			var axisWorldHalf = new Vector2[3];
			var worldPerPx    = orthoSize * 2f / renderSize;
			var maxWorldDim   = 0f;

			for (var a = 0; a < 3; a++)
			{
				RectInt r0 = trimRects[a * 2], r1 = trimRects[a * 2 + 1];
				int x0 = Mathf.Min(r0.xMin, r1.xMin), x1 = Mathf.Max(r0.xMax, r1.xMax);
				int y0 = Mathf.Min(r0.yMin, r1.yMin), y1 = Mathf.Max(r0.yMax, r1.yMax);
				axisTrims[a]     = new RectInt(x0, y0, x1 - x0, y1 - y0);
				axisWorldHalf[a] = new Vector2(axisTrims[a].width * worldPerPx * 0.5f, axisTrims[a].height * worldPerPx * 0.5f);
				maxWorldDim      = Mathf.Max(maxWorldDim, Mathf.Max(axisWorldHalf[a].x, axisWorldHalf[a].y) * 2f);
			}

			var texelsPerUnit  = maxFS / maxWorldDim;
			var axisFinalSizes = new Vector2Int[3];
			for (var a = 0; a < 3; a++)
			{
				axisFinalSizes[a] = new Vector2Int(
					Mathf.Clamp(Mathf.CeilToInt(axisWorldHalf[a].x * 2f * texelsPerUnit) / 2 * 2, 2, maxFS),
					Mathf.Clamp(Mathf.CeilToInt(axisWorldHalf[a].y * 2f * texelsPerUnit) / 2 * 2, 2, maxFS));
			}

			var pad2       = padding * 2;
			var atlasW     = axisFinalSizes.Sum(s => s.x + pad2);
			var maxFrameH  = axisFinalSizes.Max(s => s.y);
			var atlasH     = (maxFrameH + pad2) * 2;
			var atlasPx    = Enumerable.Range(0, 5).Select(_ => new Color32[atlasW * atlasH]).ToArray();
			var colOffsets = new[] { padding, axisFinalSizes[0].x + pad2 + padding, axisFinalSizes[0].x + axisFinalSizes[1].x + pad2 * 2 + padding };
			var frameUVs   = new Vector4[6];

			for (var vi = 0; vi < 6; vi++)
			{
				var axis       = vi / 2;
				var fs         = axisFinalSizes[axis];
				var dilateIter = Mathf.Max(4, Mathf.Max(fs.x, fs.y) / 32);
				var chPx       = new Color32[5][];

				for (var c = 0; c < 5; c++)
				{
					var cropped = CropAndDownsample(captures[c, vi], captures[0, vi], axisTrims[axis], fs.x, fs.y, bakeMat, c);
					chPx[c] = cropped.GetPixels32();
					DestroyImmediate(cropped);
				}

				var mask = chPx[0].Select(p => p.a > 128).ToArray();
				for (var c = 0; c < 5; c++)
				{
					var origA = chPx[c].Select(p => p.a).ToArray();
					Dilate(chPx[c], mask, fs.x, fs.y, dilateIter);
					for (var i = 0; i < origA.Length; i++) chPx[c][i].a = origA[i];
				}

				if (isLinear)
				{
					foreach (var c in new[] { 0, 4 })
					{
						for (var i = 0; i < chPx[c].Length; i++)
						{
							chPx[c][i].r = (byte)Mathf.RoundToInt(Mathf.LinearToGammaSpace(chPx[c][i].r / 255f) * 255f);
							chPx[c][i].g = (byte)Mathf.RoundToInt(Mathf.LinearToGammaSpace(chPx[c][i].g / 255f) * 255f);
							chPx[c][i].b = (byte)Mathf.RoundToInt(Mathf.LinearToGammaSpace(chPx[c][i].b / 255f) * 255f);
						}
					}
				}

				int ox = colOffsets[axis], oy = (vi % 2) * (maxFrameH + pad2) + padding, yOff = (maxFrameH - fs.y) / 2;
				for (var py = 0; py < fs.y; py++)
					for (var px = 0; px < fs.x; px++)
						for (var c = 0; c < 5; c++)
							atlasPx[c][(oy + yOff + py) * atlasW + ox + px] = chPx[c][py * fs.x + px];

				frameUVs[vi] = new Vector4((float)ox / atlasW, (float)(oy + yOff) / atlasH, (float)fs.x / atlasW, (float)fs.y / atlasH);
				for (var c = 0; c < 5; c++) DestroyImmediate(captures[c, vi]);
			}

			data.BakedOffset = offset; data.BakedExtents = extents; data.FrameUVRects = frameUVs;
			data.AtlasWidth = atlasW; data.AtlasHeight = atlasH; data.AxisFrameSizes = axisFinalSizes; data.AxisWorldHalfSizes = axisWorldHalf;

			var dir      = System.IO.Path.GetDirectoryName(AssetDatabase.GetAssetPath(data));
			var baseName = string.IsNullOrEmpty(data.name) ? data.SourcePrefab.name : data.name;
			var paths    = Channels.Select(ch => $"{dir}/{baseName}{ch.suffix}").ToArray();

			for (var c = 0; c < 5; c++)
			{
				var tex = new Texture2D(atlasW, atlasH, TextureFormat.ARGB32, true, !Channels[c].isSRGB);
				tex.SetPixels32(atlasPx[c]);
				tex.Apply();
				System.IO.File.WriteAllBytes(paths[c], tex.EncodeToPNG());
				DestroyImmediate(tex);
			}

			DestroyImmediate(bakeMat);
			AssetDatabase.Refresh();

			for (var c = 0; c < 5; c++)
			{
				if (AssetImporter.GetAtPath(paths[c]) is TextureImporter imp)
				{
					imp.textureType         = Channels[c].isNormal ? TextureImporterType.NormalMap : TextureImporterType.Default;
					imp.sRGBTexture         = Channels[c].isSRGB;
					imp.alphaIsTransparency = Channels[c].alphaIsT;
					imp.SaveAndReimport();
				}
			}

			var meshName = baseName + "_Mesh";
			if (data.BakedMesh == null)
			{
				var meshPath = $"{dir}/{meshName}.asset";
				data.BakedMesh = AssetDatabase.LoadAssetAtPath<Mesh>(meshPath) ?? new Mesh();
				if (!AssetDatabase.Contains(data.BakedMesh)) AssetDatabase.CreateAsset(data.BakedMesh, meshPath);
			}
			data.BakedMesh.name = meshName;
			BuildMesh(data, data.BakedMesh);
			EditorUtility.SetDirty(data.BakedMesh);

			var matPath = $"{dir}/{baseName}_Material.mat";
			var mat = data.Material ?? AssetDatabase.LoadAssetAtPath<Material>(matPath);
			if (mat == null)
			{
				var shader = Shader.Find("Space Graphics Toolkit/LandscapeStaticSingle");
				if (shader == null) { Debug.LogError("Shader missing."); return; }
				mat = new Material(shader);
				AssetDatabase.CreateAsset(mat, matPath);
			}

			mat.EnableKeyword("_SGT_CROSS_IMPOSTOR"); mat.SetFloat("_SGT_CrossImpostor", 1.0f);
			mat.EnableKeyword("_SGT_STATIC");         mat.SetFloat("_SGT_Static", 1.0f);
			for (var c = 0; c < 5; c++) mat.SetTexture(Channels[c].texProp, AssetDatabase.LoadAssetAtPath<Texture2D>(paths[c]));
			mat.SetVector("_BoundsOffset", data.BakedOffset);
			mat.SetVector("_BoundsExtents", data.BakedExtents);
			mat.SetFloat("_Metallic", 1.0f);
			mat.SetFloat("_SGT_SnowWrap", 1.0f);

			mat.SetFloat("_SGT_Weather", weatherMode);
			mat.DisableKeyword("_SGT_WEATHER_OFF");
			mat.DisableKeyword("_SGT_WEATHER_RAIN");
			mat.DisableKeyword("_SGT_WEATHER_SNOW");
			mat.DisableKeyword("_SGT_WEATHER_RAINANDSNOW");
			mat.EnableKeyword(weatherMode switch
			{
				1 => "_SGT_WEATHER_RAIN",
				2 => "_SGT_WEATHER_SNOW",
				3 => "_SGT_WEATHER_RAINANDSNOW",
				_ => "_SGT_WEATHER_OFF"
			});

			mat.EnableKeyword("_ALPHATEST_ON");
			mat.SetFloat("_AlphaCutoffEnable", 1.0f);

			EditorUtility.SetDirty(mat);
			data.Material = mat;

			EditorUtility.SetDirty(data);
			AssetDatabase.SaveAssets();
		}
	}
}
#endif
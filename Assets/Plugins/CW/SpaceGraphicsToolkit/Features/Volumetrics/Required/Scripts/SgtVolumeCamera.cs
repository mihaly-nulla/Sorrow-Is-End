#if __URP__ && UNITY_6000_0_OR_NEWER
	#define __HAS_RENDER_GRAPH__
#endif

#if __URP__
using UnityEngine.Rendering.Universal;
#elif __HDRP__
using UnityEngine.Rendering.HighDefinition;
#endif
#if __HAS_RENDER_GRAPH__
using UnityEngine.Rendering.RenderGraphModule;
#endif
using UnityEngine;
using UnityEngine.Rendering;
using Unity.Collections;
using Unity.Mathematics;
using System.Collections.Generic;

namespace SpaceGraphicsToolkit.Volumetrics
{
	/// <summary>This component can be added alongside your scene camera to render volumetric effects.</summary>
	[ExecuteInEditMode]
	[RequireComponent(typeof(Camera))]
	[AddComponentMenu("Space Graphics Toolkit/SGT Volume Camera")]
	public class SgtVolumeCamera : MonoBehaviour
	{
		public static LinkedList<SgtVolumeCamera> Instances = new LinkedList<SgtVolumeCamera>();

		public Camera CachedCamera { get { return cachedCamera; } } [System.NonSerialized] private Camera cachedCamera;

		public RenderTexture WholeColor { get { return wholeColor; } } [System.NonSerialized] private RenderTexture wholeColor;

		public RenderTexture WholeDepth { get { return wholeDepth; } } [System.NonSerialized] private RenderTexture wholeDepth;

		public RenderTexture OceanNormal { get { return oceanNormal; } } [System.NonSerialized] private RenderTexture oceanNormal;

		public RenderTexture OceanDepth { get { return oceanDepth; } } [System.NonSerialized] private RenderTexture oceanDepth;

		public RenderTexture CavityDepth { get { return cavityDepth; } } [System.NonSerialized] private RenderTexture cavityDepth;

		public RenderTexture SceneDepth { get { return sceneDepth; } } [System.NonSerialized] private RenderTexture sceneDepth;

		public Material FilterMaterial { get { return filterMaterial; } } [System.NonSerialized] private Material filterMaterial;

		public int PassTAA { get { return passTAA; } } [System.NonSerialized] private int passTAA;

		public int PassTAA2 { get { return passTAA2; } } [System.NonSerialized] private int passTAA2;

		// TAA History Buffers
		public RenderTexture OldColor { get { return oldColor; } } [System.NonSerialized] private RenderTexture oldColor;
		public RenderTexture OldDepth { get { return oldDepth; } } [System.NonSerialized] private RenderTexture oldDepth;

		public RenderTexture NewColor { get { return newColor; } } [System.NonSerialized] private RenderTexture newColor;

		public RenderTexture NewDepth { get { return newDepth; } } [System.NonSerialized] private RenderTexture newDepth;

		public Matrix4x4 PrevVP         = Matrix4x4.identity;
		public Vector3   PrevCamPos     = Vector3.zero;
		public Vector3   LastCamPos     = Vector3.zero;
		public bool      HasLastCamPos  = false;

		[System.NonSerialized] private LinkedListNode<SgtVolumeCamera> node;

		private static int _SGT_Volumetrics_NewSize      = Shader.PropertyToID("_SGT_Volumetrics_NewSize");
		private static int _SGT_Volumetrics_ColorTex_New = Shader.PropertyToID("_SGT_Volumetrics_ColorTex_New");
		private static int _SGT_Volumetrics_DepthTex_New = Shader.PropertyToID("_SGT_Volumetrics_DepthTex_New");
		private static int _SGT_Volumetrics_ColorTex_Old = Shader.PropertyToID("_SGT_Volumetrics_ColorTex_Old");
		private static int _SGT_Volumetrics_DepthTex_Old = Shader.PropertyToID("_SGT_Volumetrics_DepthTex_Old");

		private static RenderTargetIdentifier[] identifiers1 = new RenderTargetIdentifier[1];
		private static RenderTargetIdentifier[] identifiers2 = new RenderTargetIdentifier[2];

		public static bool HasCamera(Camera camera)
		{
			if (camera == null) return false;

			for (var n = Instances.First; n != null; n = n.Next)
			{
				if (n.Value != null && n.Value.cachedCamera == camera)
				{
					return true;
				}
			}

			return false;
		}

		public static Camera GetPrimaryCamera()
		{
			if (Instances.Count > 0 && Instances.First.Value != null && Instances.First.Value.cachedCamera != null)
			{
				return Instances.First.Value.cachedCamera;
			}

			return Camera.main;
		}

		public static bool TryGetFirstObserverWorldPosition(List<Transform> overrides, ref Vector3 worldPosition)
		{
			if (overrides != null)
			{
				for (var i = 0; i < overrides.Count; i++)
				{
					if (overrides[i] != null)
					{
						worldPosition = overrides[i].position;
						return true;
					}
				}
			}

			var primary = GetPrimaryCamera();

			if (primary != null)
			{
				worldPosition = primary.transform.position;
				return true;
			}

			return false;
		}

		public static void GetObserverPositions(List<Transform> overrides, NativeList<double3> localPositions, Transform targetSpace)
		{
			localPositions.Clear();

			if (overrides != null && overrides.Count > 0)
			{
				for (var i = 0; i < overrides.Count; i++)
				{
					if (overrides[i] != null)
					{
						localPositions.Add((float3)targetSpace.InverseTransformPoint(overrides[i].position));
					}
				}
			}

			if (localPositions.Length == 0)
			{
				for (var n = Instances.First; n != null; n = n.Next)
				{
					var vc = n.Value;

					if (vc != null && vc.isActiveAndEnabled)
					{
						localPositions.Add((float3)targetSpace.InverseTransformPoint(vc.transform.position));
					}
				}
			}

			if (localPositions.Length == 0 && Camera.main != null)
			{
				localPositions.Add((float3)targetSpace.InverseTransformPoint(Camera.main.transform.position));
			}
		}

		private static IEnumerable<CommandBuffer> ActiveCommands
		{
			get
			{
#if __HDRP__
				if (CustomDepthPass.CurrentCommands != null) yield return CustomDepthPass.CurrentCommands;
#elif __URP__
	#if __HAS_RENDER_GRAPH__
				if (CustomDepthPass.CurrentContext != null) yield return CommandBufferHelpers.GetNativeCommandBuffer(CustomDepthPass.CurrentContext.cmd);
	#else
				if (CustomDepthPass.CurrentCommands != null) yield return CustomDepthPass.CurrentCommands;
	#endif
#else
				foreach (var instance in Instances) yield return instance.activeCommandBuffer;
#endif
			}
		}

		public static void AddMRT(RenderBuffer a, RenderBuffer depth)
		{
			identifiers1[0] = a;
			foreach (var cmd in ActiveCommands) cmd.SetRenderTarget(identifiers1, depth);
		}

		public static void AddMRT(RenderBuffer a, RenderBuffer depth, Color defaultColor)
		{
			identifiers1[0] = a;
			foreach (var cmd in ActiveCommands)
			{
				cmd.SetRenderTarget(identifiers1, depth);
				cmd.ClearRenderTarget(true, true, defaultColor);
			}
		}

		public static void AddMRT(RenderBuffer a, RenderBuffer b, RenderBuffer depth)
		{
			identifiers2[0] = a;
			identifiers2[1] = b;
			foreach (var cmd in ActiveCommands) cmd.SetRenderTarget(identifiers2, depth);
		}

		public static void AddMRT(RenderBuffer a, RenderBuffer b, RenderBuffer depth, Color defaultColor)
		{
			identifiers2[0] = a;
			identifiers2[1] = b;
			foreach (var cmd in ActiveCommands)
			{
				cmd.SetRenderTarget(identifiers2, depth);
				cmd.ClearRenderTarget(true, true, defaultColor);
			}
		}

		public static void AddDrawMesh(Mesh mesh, int submesh, Matrix4x4 matrix, Material material, int pass)
		{
			foreach (var cmd in ActiveCommands) cmd.DrawMesh(mesh, matrix, material, submesh, pass);
		}

		public static void AddDrawMesh(Mesh mesh, int submesh, Matrix4x4 matrix, Material material, int pass, MaterialPropertyBlock properties)
		{
			foreach (var cmd in ActiveCommands) cmd.DrawMesh(mesh, matrix, material, submesh, pass, properties);
		}

		public static void AddDrawMeshInstancedProcedural(Mesh mesh, int submesh, Material material, int pass, int count, MaterialPropertyBlock properties)
		{
			foreach (var cmd in ActiveCommands) cmd.DrawMeshInstancedProcedural(mesh, submesh, material, pass, count, properties);
		}

		public bool PrepareBuffers(int downscale, bool highPrecision, bool taa, int checkerboard)
		{
			if (CachedCamera == null) return false;

			var cb     = Mathf.Clamp(checkerboard, 1, 8);
			var highW  = Mathf.Max(1, CachedCamera.pixelWidth / downscale);
			var highH  = Mathf.Max(1, CachedCamera.pixelHeight / downscale);
			var lowW   = Mathf.Max(1, Mathf.CeilToInt(highW / (float)cb));
			var lowH   = Mathf.Max(1, Mathf.CeilToInt(highH / (float)cb));
			var format = highPrecision ? RenderTextureFormat.ARGBHalf : RenderTextureFormat.ARGB32;

			if (wholeColor != null && (wholeColor.width != highW || wholeColor.height != highH || wholeColor.format != format))
			{
				ReleaseBuffers();
			}

			if (wholeColor == null)
			{
				wholeColor  = RenderTexture.GetTemporary(highW, highH, 0, format);
				wholeDepth  = RenderTexture.GetTemporary(highW, highH, 0, RenderTextureFormat.RFloat);
				sceneDepth  = RenderTexture.GetTemporary(highW, highH, 0, RenderTextureFormat.RFloat);
				oceanNormal = RenderTexture.GetTemporary(CachedCamera.pixelWidth, CachedCamera.pixelHeight, 24, RenderTextureFormat.ARGBHalf);
				oceanDepth  = RenderTexture.GetTemporary(CachedCamera.pixelWidth, CachedCamera.pixelHeight, 0, RenderTextureFormat.RFloat);
				cavityDepth = RenderTexture.GetTemporary(highW, highH, 0, RenderTextureFormat.RGFloat);
			}

			if (filterMaterial == null || filterMaterial.shader == null)
			{
				if (filterMaterial != null) DestroyImmediate(filterMaterial);

				filterMaterial = CW.Common.CwHelper.CreateTempMaterial("Filter Mat", "Hidden/SgtVolumeFilter");
				passTAA        = filterMaterial.FindPass("TAA");
				passTAA2       = filterMaterial.FindPass("TAA2");
			}

			// Enable history buffers if either TAA or Checkerboard is active
			if (taa == true || cb > 1)
			{
				if (oldColor == null || oldColor.width != highW || oldColor.height != highH || oldColor.format != format || newColor == null || newColor.width != lowW)
				{
					if (oldColor != null) RenderTexture.ReleaseTemporary(oldColor);
					if (oldDepth != null) RenderTexture.ReleaseTemporary(oldDepth);
					if (newColor != null) RenderTexture.ReleaseTemporary(newColor);
					if (newDepth != null) RenderTexture.ReleaseTemporary(newDepth);

					// History buffers remain full size
					oldColor = RenderTexture.GetTemporary(highW, highH, 0, format);
					oldDepth = RenderTexture.GetTemporary(highW, highH, 0, RenderTextureFormat.RFloat);

					// Temp buffers are downscaled for the checkerboard
					newColor = RenderTexture.GetTemporary(lowW, lowH, 0, format);
					newDepth = RenderTexture.GetTemporary(lowW, lowH, 0, RenderTextureFormat.RFloat);

					Graphics.Blit(Texture2D.blackTexture, oldColor);
					Graphics.Blit(Texture2D.blackTexture, oldDepth);
				}

				filterMaterial.SetVector(_SGT_Volumetrics_NewSize, new Vector4(lowW, lowH, 1.0f / lowW, 1.0f / lowH));
				filterMaterial.SetTexture(_SGT_Volumetrics_ColorTex_New, newColor);
				filterMaterial.SetTexture(_SGT_Volumetrics_DepthTex_New, newDepth);
				filterMaterial.SetTexture(_SGT_Volumetrics_ColorTex_Old, oldColor);
				filterMaterial.SetTexture(_SGT_Volumetrics_DepthTex_Old, oldDepth);
			}
			else
			{
				if (oldColor != null) { RenderTexture.ReleaseTemporary(oldColor); oldColor = null; }
				if (oldDepth != null) { RenderTexture.ReleaseTemporary(oldDepth); oldDepth = null; }
				if (newColor != null) { RenderTexture.ReleaseTemporary(newColor); newColor = null; }
				if (newDepth != null) { RenderTexture.ReleaseTemporary(newDepth); newDepth = null; }
			}

			return true;
		}

		public void ReleaseBuffers()
		{
			if (wholeColor  != null) { RenderTexture.ReleaseTemporary(wholeColor);  wholeColor  = null; }
			if (wholeDepth  != null) { RenderTexture.ReleaseTemporary(wholeDepth);  wholeDepth  = null; }
			if (sceneDepth  != null) { RenderTexture.ReleaseTemporary(sceneDepth);  sceneDepth  = null; }
			if (oceanNormal != null) { RenderTexture.ReleaseTemporary(oceanNormal); oceanNormal = null; }
			if (oceanDepth  != null) { RenderTexture.ReleaseTemporary(oceanDepth);  oceanDepth  = null; }
			if (cavityDepth != null) { RenderTexture.ReleaseTemporary(cavityDepth); cavityDepth = null; }
			if (oldColor    != null) { RenderTexture.ReleaseTemporary(oldColor);    oldColor    = null; }
			if (oldDepth    != null) { RenderTexture.ReleaseTemporary(oldDepth);    oldDepth    = null; }
			if (newColor    != null) { RenderTexture.ReleaseTemporary(newColor);    newColor    = null; }
			if (newDepth    != null) { RenderTexture.ReleaseTemporary(newDepth);    newDepth    = null; }
		}

#if __HDRP__
		private CustomPassVolume oceanPassVolume;
		private CustomPassVolume customPassVolume;

		private CustomPassVolume SetupVolume(CustomPassInjectionPoint point)
		{
			var vol = System.Array.Find(gameObject.GetComponents<CustomPassVolume>(), v => v.injectionPoint == point);
			if (vol == null)
			{
				vol = gameObject.AddComponent<CustomPassVolume>();
				vol.hideFlags      = HideFlags.DontSave;
				vol.injectionPoint = point;
			}
			vol.enabled      = true;
			vol.isGlobal     = false;
			vol.targetCamera = cachedCamera;
			return vol;
		}

		public virtual void OnEnable()
		{
			node         = Instances.AddLast(this);
			cachedCamera = GetComponent<Camera>();
			cachedCamera.depthTextureMode |= DepthTextureMode.Depth;

			oceanPassVolume  = SetupVolume(CustomPassInjectionPoint.BeforeRendering);
			customPassVolume = SetupVolume(CustomPassInjectionPoint.AfterOpaqueDepthAndNormal);

			var oceanPass = oceanPassVolume.customPasses.Find(p => p is CustomDepthPass) as CustomDepthPass ?? (CustomDepthPass)oceanPassVolume.AddPassOfType<CustomDepthPass>();
			oceanPass.parent  = this;
			oceanPass.isOcean = true;

			var depthPass = customPassVolume.customPasses.Find(p => p is CustomDepthPass) as CustomDepthPass ?? (CustomDepthPass)customPassVolume.AddPassOfType<CustomDepthPass>();
			depthPass.parent  = this;
			depthPass.isOcean = false;
		}

		public virtual void OnDisable()
		{
			if (node != null) { Instances.Remove(node); node = null; }
			HasLastCamPos = false;

			oceanPassVolume.enabled  = false;
			customPassVolume.enabled = false;
			ReleaseBuffers();
		}
#elif __URP__
		private CustomDepthPass oceanPass;
		private CustomDepthPass pass;

		public virtual void OnEnable()
		{
			node = Instances.AddLast(this);

			RenderPipelineManager.beginCameraRendering += HandleCameraRendering;

			cachedCamera = GetComponent<Camera>();
			cachedCamera.depthTextureMode |= DepthTextureMode.Depth;

			oceanPass = new CustomDepthPass { renderPassEvent = RenderPassEvent.BeforeRenderingOpaques, parent = this, isOcean = true };
			pass      = new CustomDepthPass { renderPassEvent = RenderPassEvent.BeforeRenderingTransparents, parent = this, isOcean = false };
		}

		public virtual void OnDisable()
		{
			if (node != null) { Instances.Remove(node); node = null; }
			HasLastCamPos = false;

			RenderPipelineManager.beginCameraRendering -= HandleCameraRendering;
			ReleaseBuffers();
		}

		private void HandleCameraRendering(ScriptableRenderContext context, Camera camera)
		{
			if (camera.gameObject == gameObject)
			{
				var data = camera.GetComponent<UniversalAdditionalCameraData>() ?? camera.gameObject.AddComponent<UniversalAdditionalCameraData>();
				data.requiresDepthTexture = true;
				data.scriptableRenderer.EnqueuePass(oceanPass);
				data.scriptableRenderer.EnqueuePass(pass);
			}
		}
#else // BiRP
		private CommandBuffer oceanCommandBuffer;
		private CommandBuffer commandBuffer;
		private CommandBuffer activeCommandBuffer;

		public virtual void OnEnable()
		{
			node = Instances.AddLast(this);

			oceanCommandBuffer  = new CommandBuffer();
			commandBuffer       = new CommandBuffer();
			activeCommandBuffer = commandBuffer;

			cachedCamera = GetComponent<Camera>();
			cachedCamera.AddCommandBuffer(CameraEvent.BeforeForwardOpaque, oceanCommandBuffer);
			cachedCamera.AddCommandBuffer(CameraEvent.AfterImageEffectsOpaque, commandBuffer);
			cachedCamera.depthTextureMode |= DepthTextureMode.Depth;
		}

		public virtual void OnDisable()
		{
			if (node != null) { Instances.Remove(node); node = null; }
			HasLastCamPos = false;

			cachedCamera.RemoveCommandBuffer(CameraEvent.BeforeForwardOpaque, oceanCommandBuffer);
			cachedCamera.RemoveCommandBuffer(CameraEvent.AfterImageEffectsOpaque, commandBuffer);

			oceanCommandBuffer.Release();
			commandBuffer.Release();

			ReleaseBuffers();
		}

		private void OnPreRender()
		{
			oceanCommandBuffer.Clear();
			activeCommandBuffer = oceanCommandBuffer;
			SgtVolumeManager.RenderOcean(this);
			activeCommandBuffer = commandBuffer;
		}

		[ImageEffectOpaque]
		private void OnRenderImage(RenderTexture src, RenderTexture dest)
		{
			commandBuffer.Clear();
			Graphics.Blit(src, dest);

			activeCommandBuffer = commandBuffer;
			SgtVolumeManager.RenderVolumetrics(this, vm => commandBuffer.Blit(default(Texture), SceneDepth, vm.DepthMaterial, vm.PassSceneDepth));

			RenderTexture.active = dest;
		}
#endif
	}

#if __URP__
	public class CustomDepthPass : ScriptableRenderPass
	{
		public SgtVolumeCamera parent;
		public bool isOcean;

		#if __HAS_RENDER_GRAPH__
			public static UnsafeGraphContext CurrentContext;

			private class PassData
			{
				internal SgtVolumeCamera vc;
				internal bool isOcean;
			}

			public override void RecordRenderGraph(UnityEngine.Rendering.RenderGraphModule.RenderGraph renderGraph, ContextContainer frameContext)
			{
				using (var builder = renderGraph.AddUnsafePass<PassData>(isOcean ? "Draw ocean" : "Draw normals", out var passData))
				{
					passData.vc      = parent;
					passData.isOcean = isOcean;

					if (isOcean == false)
					{
						ConfigureInput(ScriptableRenderPassInput.Depth);
						builder.UseTexture(frameContext.Get<UniversalResourceData>().cameraDepthTexture);
					}

					builder.AllowPassCulling(false);
					builder.SetRenderFunc((PassData data, UnsafeGraphContext context) =>
					{
						CurrentContext = context;
						var cmd = CommandBufferHelpers.GetNativeCommandBuffer(context.cmd);

						if (data.isOcean)
						{
							SgtVolumeManager.RenderOcean(data.vc);
						}
						else
						{
							SgtVolumeManager.RenderVolumetrics(data.vc, vm =>
							{
								cmd.SetRenderTarget(data.vc.SceneDepth.colorBuffer, data.vc.SceneDepth.depthBuffer);
								cmd.DrawMesh(CW.Common.CwHelper.GetQuadMesh(), Matrix4x4.identity, vm.DepthMaterial, 0, vm.PassSceneDepth);
							});
						}
					});
				}
			}
		#else
			public static CommandBuffer CurrentCommands;

			public override void Execute(ScriptableRenderContext context, ref RenderingData renderingData)
			{
				CurrentCommands = CommandBufferPool.Get(isOcean ? "SgtVolumeCameraOcean" : "SgtVolumeCamera");

				if (isOcean)
				{
					SgtVolumeManager.RenderOcean(parent);
				}
				else
				{
					SgtVolumeManager.RenderVolumetrics(parent, vm => CurrentCommands.Blit(default(Texture), parent.SceneDepth, vm.DepthMaterial, vm.PassSceneDepth));
				}

				context.ExecuteCommandBuffer(CurrentCommands);
				CommandBufferPool.Release(CurrentCommands);
			}
		#endif
	}
#elif __HDRP__
	[System.Serializable]
	public class CustomDepthPass : CustomPass
	{
		public SgtVolumeCamera parent;
		public bool isOcean;

		public static CommandBuffer CurrentCommands;

		protected override void Execute(CustomPassContext ctx)
		{
			CurrentCommands = ctx.cmd;
			try
			{
				if (parent != null && parent.gameObject == ctx.hdCamera.camera.gameObject)
				{
					if (isOcean)
					{
						SgtVolumeManager.RenderOcean(parent);
					}
					else
					{
						SgtVolumeManager.RenderVolumetrics(parent, vm => ctx.cmd.Blit(ctx.cameraDepthBuffer, parent.SceneDepth, vm.DepthMaterial, vm.PassSceneDepth));
					}
				}
			}
			finally
			{
				CurrentCommands = null;
			}
		}
	}
#endif
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Volumetrics
{
	using CW.Common;

	[UnityEditor.CanEditMultipleObjects]
	[UnityEditor.CustomEditor(typeof(SgtVolumeCamera))]
	public class SgtVolumeCamera_Editor : CwEditor
	{
		public static void Require()
		{
			var found = false;

			foreach (var camera in Camera.allCameras)
			{
				if (camera.GetComponent<SgtVolumeCamera>() != null)
				{
					found = true; break;
				}
			}

			if (found == false)
			{
				Separator();

				if (Camera.main != null)
				{
					if (Camera.main.GetComponent<SgtVolumeCamera>() == null)
					{
						if (HelpButton("This component requires your camera to have the " + typeof(SgtVolumeCamera).Name + " component, but it doesn't.", UnityEditor.MessageType.Error, "Fix", 50.0f) == true)
						{
							CwHelper.GetOrAddComponent<SgtVolumeCamera>(Camera.main.gameObject);

							CW.Common.CwHelper.SelectAndPing(Camera.main);
						}
					}
				}
				else
				{
					Error("This component requires the main camera in your scene to have the " + typeof(SgtVolumeCamera).Name + " component, but it doesn't, nor is any camera tagged as MainCamera.");
				}
			}
		}

		private static bool debug;

		protected override void OnInspector()
		{
			SgtVolumeCamera tgt; SgtVolumeCamera[] tgts; GetTargets(out tgt, out tgts);

			Info("This component will render volumetric effects to this camera.");

			debug = UnityEditor.EditorGUILayout.Toggle("Debug", debug);

			if (debug == true)
			{
				BeginDisabled();
					UnityEditor.EditorGUILayout.ObjectField("Color", tgt.WholeColor, typeof(RenderTexture), true);
					UnityEditor.EditorGUILayout.ObjectField("Depth", tgt.WholeDepth, typeof(RenderTexture), true);

					Separator();

					UnityEditor.EditorGUILayout.ObjectField("SceneDepth", tgt.SceneDepth, typeof(RenderTexture), true);

					Separator();

					UnityEditor.EditorGUILayout.ObjectField("OceanNormal", tgt.OceanNormal, typeof(RenderTexture), true);
					UnityEditor.EditorGUILayout.ObjectField("OceanDepth",  tgt.OceanDepth,  typeof(RenderTexture), true);
					UnityEditor.EditorGUILayout.ObjectField("Cavity", tgt.CavityDepth, typeof(RenderTexture), true);

					Separator();

					UnityEditor.EditorGUILayout.ObjectField("NewColor", tgt.NewColor, typeof(RenderTexture), true);
					UnityEditor.EditorGUILayout.ObjectField("NewDepth", tgt.NewDepth, typeof(RenderTexture), true);
				EndDisabled();
			}
		}
	}
}
#endif
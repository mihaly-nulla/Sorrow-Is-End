using UnityEngine;
using Unity.Mathematics;
using CW.Common;

namespace SpaceGraphicsToolkit.Volumetrics
{
	/// <summary>This is the base class for rendering volumetric space phenomena like nebulae.</summary>
	public abstract class SgtVolumeRenderer : MonoBehaviour
	{
		/// <summary>The Material used to render the outer bounds of the volume.</summary>
		public Material SurfaceMaterial { set { surfaceMaterial = value; } get { return surfaceMaterial; } } [SerializeField] [UnityEngine.Serialization.FormerlySerializedAs("nebulaMaterial")] private Material surfaceMaterial;

		/// <summary>The Material containing the blit shader and its visual settings.</summary>
		public Material SettingsMaterial { set { if (settingsMaterial != value) { settingsMaterial = value; materialDirty = true; } } get { return settingsMaterial; } } [SerializeField] private Material settingsMaterial;

		/// <summary>The camera the volume will be rendered from. None/null = Main Camera.</summary>
		public Camera Observer { set { observer = value; } get { return observer; } } [SerializeField] private Camera observer;

		/// <summary>The size of the volume in local space.</summary>
		public Vector3 Size { set { size = value; } get { return size; } } [SerializeField] private Vector3 size = new Vector3(1.0f, 1.0f, 1.0f);

		/// <summary>The radius of the volume in local space.</summary>
		public float Radius { set { radius = value; } get { return radius; } } [SerializeField] private float radius = 1000.0f;

		/// <summary>The volume will fade with foreground objects by this distance in world space.</summary>
		public float DepthFade { set { depthFade = value; } get { return depthFade; } } [SerializeField] private float depthFade = 100.0f;

		/// <summary>How many samples to take through the volume.</summary>
		public int StepCount { set { stepCount = value; } get { return stepCount; } } [SerializeField] [Range(8, 512)] private int stepCount = 32;

		/// <summary>The ray march step distance increase per step.</summary>
		public float ScaleStep { set { scaleStep = value; } get { return scaleStep; } } [SerializeField] [Range(1.0f, 1.1f)] private float scaleStep = 1.0f;

		/// <summary>The downscale factor relative to screen resolution (1 = full screen, 2 = half screen, 3 = one third, etc.).</summary>
		public int Downscale { set { downscale = Mathf.Max(1, value); } get { return downscale; } } [SerializeField] [Range(1, 8)] private int downscale = 1;

		/// <summary>The checkerboard factor for temporal ray marching (1 = off, 2 = 2x2 over 4 frames, 3 = 3x3 over 9 frames, etc.).</summary>
		public int Checkerboard { set { checkerboard = Mathf.Max(1, value); } get { return checkerboard; } } [SerializeField] [Range(1, 8)] private int checkerboard = 1;

		/// <summary>The strength of the temporal anti-aliasing smoothing.</summary>
		public float TAA { set { taa = value; } get { return taa; } } [SerializeField] [Range(0.00f, 1.0f)] private float taa = 1.0f;

		/// <summary>The cached bounding box of the rendered volume in world space.</summary>
		public Bounds Bounds { set { bounds = value; } get { return bounds; } } [System.NonSerialized] private Bounds bounds;

		[System.NonSerialized] private Material clonedSettingsMaterial;
		[System.NonSerialized] private Material sourceSettingsMaterial;
		[System.NonSerialized] private bool     materialDirty = true;

		[System.NonSerialized] private MaterialPropertyBlock properties;
		[System.NonSerialized] private RenderTexture         historyColorRT;
		[System.NonSerialized] private RenderTexture         historyDepthRT;

		[System.NonSerialized] private int lastSettingsMaterialCRC;
		[System.NonSerialized] private int frameIndex;
		[System.NonSerialized] private int accumFrames;

		private Matrix4x4 oldLocalToWorld   = Matrix4x4.identity;
		private Matrix4x4 oldWorldToLocal   = Matrix4x4.identity;
		private Matrix4x4 oldViewProj       = Matrix4x4.identity;
		private Vector4   oldViewportRect   = new Vector4(0.0f, 0.0f, 1.0f, 1.0f);
		private Vector3   oldWorldCameraPos = Vector3.zero;

		private Vector3 oldQuadCorner0 = Vector3.zero;
		private Vector3 oldQuadCorner1 = Vector3.zero;
		private Vector3 oldQuadCorner2 = Vector3.zero;
		private Vector3 oldQuadCorner3 = Vector3.zero;

		private readonly Vector3[]      currentCorners = new Vector3[4];
		private readonly RenderBuffer[] mrtBuffers     = new RenderBuffer[2];

		private static readonly int[] Order2 = { 0, 3, 1, 2 };
		private static readonly int[] Order4 = { 0, 10, 5, 15, 8, 2, 13, 7, 4, 14, 1, 11, 12, 6, 9, 3 };

		private static Mesh cachedSphereMesh;

		private static Mesh GetSphereMesh()
		{
			if (cachedSphereMesh == null)
			{
				var temp = GameObject.CreatePrimitive(PrimitiveType.Sphere);
				cachedSphereMesh = temp.GetComponent<MeshFilter>().sharedMesh;
				DestroyImmediate(temp);
			}

			return cachedSphereMesh;
		}

		private static int CheckerPhase(int frame, int cb)
		{
			var n = cb * cb;
			var i = ((frame % n) + n) % n;
			if (cb == 2) return Order2[i];
			if (cb == 4) return Order4[i];
			return (i * 5 + 3) % n;
		}

		public Material ClonedSettingsMaterial
		{
			get
			{
				if (clonedSettingsMaterial == null && settingsMaterial != null)
				{
					SyncSettingsMaterial();
				}

				return clonedSettingsMaterial;
			}
		}

		public RenderTexture HistoryColorRT
		{
			get
			{
				return historyColorRT;
			}
		}

		public RenderTexture HistoryDepthRT
		{
			get
			{
				return historyDepthRT;
			}
		}

		public Vector3[] CurrentCorners
		{
			get
			{
				return currentCorners;
			}
		}

		public void SyncSettingsMaterial()
		{
			if (settingsMaterial != null)
			{
				if (clonedSettingsMaterial == null)
				{
					clonedSettingsMaterial = CwHelper.CreateTempMaterial(settingsMaterial.name + " (Clone)", settingsMaterial);
				}
				else
				{
					var keywords = clonedSettingsMaterial.shaderKeywords;
					clonedSettingsMaterial.CopyPropertiesFromMaterial(settingsMaterial);
					clonedSettingsMaterial.shaderKeywords = keywords;
				}

				sourceSettingsMaterial = settingsMaterial;
				materialDirty          = false;
			}
		}

		protected virtual void OnEnable()
		{
			if (properties == null)
			{
				properties = new MaterialPropertyBlock();
			}

			materialDirty = true;
		}

		protected virtual void OnDisable()
		{
			if (historyColorRT != null) RenderTexture.ReleaseTemporary(historyColorRT);
			if (historyDepthRT != null) RenderTexture.ReleaseTemporary(historyDepthRT);

			historyColorRT = null;
			historyDepthRT = null;

			if (clonedSettingsMaterial != null)
			{
				CwHelper.Destroy(clonedSettingsMaterial);
				clonedSettingsMaterial = null;
			}
		}

		protected virtual void OnValidate()
		{
			materialDirty = true;
		}

		private static readonly double LOG_K           = 0.0001;
		private static readonly double MAX_WORLD_DIST  = 1e27;
		private static readonly double LOG_DENOMINATOR = System.Math.Log(1.0 + MAX_WORLD_DIST * LOG_K);

		public static Bounds ScaleToFarClipPlane(Bounds bounds, Camera camera, float depthOffset = 0.0f)
		{
			var camTransform = camera.transform;
			var camPos       = camTransform.position;
			var camForward   = camTransform.forward;
			var nearClip     = camera.nearClipPlane;
			var farClip      = camera.farClipPlane;
			var center       = bounds.center;
			var size         = bounds.size;
			var toCenter     = center - camPos;
			var dist         = toCenter.magnitude;
			var cameraInside = bounds.Contains(camPos);
			var startDist    = farClip * 0.25f;
			var maxDist      = farClip * 0.9f;
			var sortDist     = dist;

			if (dist > startDist && dist > 0.0f)
			{
				var excess     = (double)(dist - startDist);
				var compressed = startDist + (maxDist - startDist) * (System.Math.Log(1.0 + excess * LOG_K) / LOG_DENOMINATOR);
				var scale      = (float)(compressed / dist);

				size     *= scale;
				sortDist  = (float)compressed;
			}

			if (depthOffset != 0.0f)
			{
				sortDist = Mathf.Clamp(sortDist + depthOffset, nearClip, farClip);
			}

			// Place center on camForward so radial distance and view-space Z are identical
			bounds.center = camPos + camForward * sortDist;
			bounds.size   = size;

			if (cameraInside && !bounds.Contains(camPos))
			{
				var delta = camPos - bounds.center;
				var minSize = new Vector3(
					Mathf.Abs(delta.x) * 2.0f,
					Mathf.Abs(delta.y) * 2.0f,
					Mathf.Abs(delta.z) * 2.0f
				);
				bounds.size = Vector3.Max(bounds.size, minSize);
			}

			return bounds;
		}

		private void RenderMRT(RenderTexture colorTarget, RenderTexture depthTarget, int pass)
		{
			var oldActive = RenderTexture.active;
			var oldWrite  = GL.sRGBWrite;

			GL.sRGBWrite = false;

			mrtBuffers[0] = colorTarget.colorBuffer;
			mrtBuffers[1] = depthTarget.colorBuffer;
			Graphics.SetRenderTarget(mrtBuffers, colorTarget.depthBuffer);

			var matToUse = clonedSettingsMaterial != null ? clonedSettingsMaterial : settingsMaterial;
			matToUse.SetPass(pass);
			GL.PushMatrix();
			GL.LoadOrtho();
			GL.Begin(GL.QUADS);
			GL.TexCoord2(0, 0); GL.Vertex3(0, 0, 0);
			GL.TexCoord2(0, 1); GL.Vertex3(0, 1, 0);
			GL.TexCoord2(1, 1); GL.Vertex3(1, 1, 0);
			GL.TexCoord2(1, 0); GL.Vertex3(1, 0, 0);
			GL.End();
			GL.PopMatrix();

			GL.sRGBWrite = oldWrite;
			RenderTexture.active = oldActive;
		}

		private bool CalculateCroppedQuad(Camera cam, Vector3[] corners, out Vector4 viewportRect)
		{
			viewportRect = new Vector4(0.0f, 0.0f, 1.0f, 1.0f);

			Vector3 s = Vector3.Scale(transform.lossyScale, size);
			double r = radius * Mathf.Max(Mathf.Abs(s.x), Mathf.Abs(s.y), Mathf.Abs(s.z));
			Vector3 c = cam.worldToCameraMatrix.MultiplyPoint3x4(transform.position);
			double cx = c.x, cy = c.y, depth = -c.z;
			double near = cam.nearClipPlane, far = cam.farClipPlane;
			bool ortho = cam.orthographic;
			Matrix4x4 P = cam.projectionMatrix;

			far = double.MaxValue;

			if (r <= 0 || depth + r < near || depth - r > far) return false;

			void Axis(double a, double scale, double o, out double lo, out double hi)
			{
				if (ortho) { lo = scale * (a - r) + o; hi = scale * (a + r) + o; }
				else
				{
					double phi = math.atan2(a, depth), th = math.asin(r / math.sqrt(a * a + depth * depth));
					lo = scale * math.tan(phi - th) + o; hi = scale * math.tan(phi + th) + o;
				}
				if (lo > hi) { double t = lo; lo = hi; hi = t; }
			}

			double ox = ortho ? P.m03 : -P.m02, oy = ortho ? P.m13 : -P.m12;
			double minU = 0, maxU = 1, minV = 0, maxV = 1;

			if (!(cx * cx + cy * cy + depth * depth <= r * r || depth - r <= near))
			{
				Axis(cx, P.m00, ox, out minU, out maxU);
				Axis(cy, P.m11, oy, out minV, out maxV);
				minU = minU * 0.5 + 0.5; maxU = maxU * 0.5 + 0.5;
				minV = minV * 0.5 + 0.5; maxV = maxV * 0.5 + 0.5;
				if (maxU <= 0 || minU >= 1 || maxV <= 0 || minV >= 1) return false;
				minU = math.max(minU, 0); maxU = math.min(maxU, 1);
				minV = math.max(minV, 0); maxV = math.min(maxV, 1);
			}

			viewportRect = new Vector4((float)minU, (float)minV, (float)maxU, (float)maxV);

			double D = math.min(math.max(depth + r, near * 1.001), far * 0.999);
			double w = ortho ? 1 : D;
			Vector3 Corner(double u, double v) => cam.cameraToWorldMatrix.MultiplyPoint3x4(new Vector3(
				(float)((2 * u - 1 - ox) * w / P.m00),
				(float)((2 * v - 1 - oy) * w / P.m11),
				(float)-D));

			corners[0] = Corner(minU, minV);
			corners[1] = Corner(maxU, minV);
			corners[2] = Corner(maxU, maxV);
			corners[3] = Corner(minU, maxV);
			return true;
		}

		private static readonly int _SGT_LocalToWorld     = Shader.PropertyToID("_SGT_LocalToWorld");
		private static readonly int _SGT_WorldToLocal     = Shader.PropertyToID("_SGT_WorldToLocal");
		private static readonly int _SGT_CameraPos        = Shader.PropertyToID("_SGT_CameraPos");
		private static readonly int _SGT_StepData         = Shader.PropertyToID("_SGT_StepData");
		private static readonly int _SGT_Color            = Shader.PropertyToID("_SGT_Color");
		private static readonly int _SGT_TAABlend         = Shader.PropertyToID("_SGT_TAABlend");
		private static readonly int _SGT_ColorMap         = Shader.PropertyToID("_SGT_ColorMap");
		private static readonly int _SGT_DepthMap         = Shader.PropertyToID("_SGT_DepthMap");
		private static readonly int _SGT_DepthFade        = Shader.PropertyToID("_SGT_DepthFade");
		private static readonly int _SGT_VolumeSize       = Shader.PropertyToID("_SGT_VolumeSize");
		private static readonly int _SGT_OldColorMap      = Shader.PropertyToID("_SGT_OldColorMap");
		private static readonly int _SGT_OldDepthMap      = Shader.PropertyToID("_SGT_OldDepthMap");
		private static readonly int _SGT_OldLocalToWorld  = Shader.PropertyToID("_SGT_OldLocalToWorld");
		private static readonly int _SGT_OldWorldToLocal  = Shader.PropertyToID("_SGT_OldWorldToLocal");
		private static readonly int _SGT_OldViewProj      = Shader.PropertyToID("_SGT_OldViewProj");
		private static readonly int _SGT_OldViewportRect  = Shader.PropertyToID("_SGT_OldViewportRect");
		private static readonly int _SGT_OldCameraPos     = Shader.PropertyToID("_SGT_OldCameraPos");
		private static readonly int _SGT_AnimationData    = Shader.PropertyToID("_SGT_AnimationData");
		private static readonly int _SGT_ObjectToWorld    = Shader.PropertyToID("_SGT_ObjectToWorld");
		private static readonly int _SGT_WorldToObject    = Shader.PropertyToID("_SGT_WorldToObject");

		private static readonly int _SGT_QuadCorner0    = Shader.PropertyToID("_SGT_QuadCorner0");
		private static readonly int _SGT_QuadCorner1    = Shader.PropertyToID("_SGT_QuadCorner1");
		private static readonly int _SGT_QuadCorner2    = Shader.PropertyToID("_SGT_QuadCorner2");
		private static readonly int _SGT_QuadCorner3    = Shader.PropertyToID("_SGT_QuadCorner3");

		private static readonly int _SGT_OldQuadCorner0 = Shader.PropertyToID("_SGT_OldQuadCorner0");
		private static readonly int _SGT_OldQuadCorner1 = Shader.PropertyToID("_SGT_OldQuadCorner1");
		private static readonly int _SGT_OldQuadCorner2 = Shader.PropertyToID("_SGT_OldQuadCorner2");
		private static readonly int _SGT_OldQuadCorner3 = Shader.PropertyToID("_SGT_OldQuadCorner3");

		private static readonly int _SGT_VolumeCenter   = Shader.PropertyToID("_SGT_VolumeCenter");
		private static readonly int _SGT_VolumeRadius   = Shader.PropertyToID("_SGT_VolumeRadius");

		private static readonly int _SGT_CheckerboardOffset = Shader.PropertyToID("_SGT_CheckerboardOffset");
		private static readonly int _SGT_CheckerboardData   = Shader.PropertyToID("_SGT_CheckerboardData");
		private static readonly int _SGT_AccumData          = Shader.PropertyToID("_SGT_AccumData");

		private static float Halton(int index, int radix)
		{
			float result = 0f;
			float fraction = 1f / radix;
			while (index > 0)
			{
				result += (index % radix) * fraction;
				index /= radix;
				fraction /= radix;
			}
			return result;
		}

		protected virtual void UpdateMaterialSettings(Material mat)
		{
		}

		protected virtual void HandleMaterial()
		{
		}

		protected virtual Vector4 GetAnimationData()
		{
			return Vector4.zero;
		}

#if UNITY_EDITOR
		protected virtual void OnDrawGizmosSelected()
		{
			Gizmos.matrix = Matrix4x4.Scale(size) * transform.localToWorldMatrix;

			Gizmos.DrawWireSphere(Vector3.zero, radius);
		}
#endif

		protected virtual void LateUpdate()
		{
			var finalCamera = observer != null ? observer : Camera.main;
			if (finalCamera == null || surfaceMaterial == null || settingsMaterial == null) return;

			if (!CalculateCroppedQuad(finalCamera, currentCorners, out var currentViewportRect))
			{
				return;
			}

			var lossyScale     = transform.lossyScale;
			var worldScale     = Vector3.Scale(lossyScale, size);
			var maxWorldScale  = Mathf.Max(Mathf.Abs(worldScale.x), Mathf.Max(Mathf.Abs(worldScale.y), Mathf.Abs(worldScale.z)));
			var maxWorldRadius = radius * maxWorldScale;

			var localToWorld = transform.localToWorldMatrix * Matrix4x4.Scale(size * radius);
			var worldToLocal = localToWorld.inverse;
			var currentViewProj = GL.GetGPUProjectionMatrix(finalCamera.projectionMatrix, false) * finalCamera.worldToCameraMatrix;

#if UNITY_EDITOR
			if (settingsMaterial != null)
			{
				var currentCRC = settingsMaterial.ComputeCRC();
				if (currentCRC != lastSettingsMaterialCRC)
				{
					lastSettingsMaterialCRC = currentCRC;
					materialDirty           = true;
				}
			}
#endif
			if (clonedSettingsMaterial == null || sourceSettingsMaterial != settingsMaterial || materialDirty == true)
			{
				SyncSettingsMaterial();
			}

			UpdateMaterialSettings(clonedSettingsMaterial);
			HandleMaterial();

			var minX = float.MaxValue; var maxX = float.MinValue;
			var minY = float.MaxValue; var maxY = float.MinValue;

			for (var i = 0; i < 4; i++)
			{
				var screenPt = finalCamera.WorldToScreenPoint(currentCorners[i]);
				minX = Mathf.Min(minX, screenPt.x);
				maxX = Mathf.Max(maxX, screenPt.x);
				minY = Mathf.Min(minY, screenPt.y);
				maxY = Mathf.Max(maxY, screenPt.y);
			}

			var factorScale     = Mathf.Max(1, downscale);
			var cbFactor        = Mathf.Max(1, checkerboard);

			var maxTargetWidth  = Mathf.Max(16, finalCamera.pixelWidth / factorScale);
			var maxTargetHeight = Mathf.Max(16, finalCamera.pixelHeight / factorScale);

			var rawWidth  = Mathf.CeilToInt(maxX - minX);
			var rawHeight = Mathf.CeilToInt(maxY - minY);

			var cappedWidth  = Mathf.Min(rawWidth, maxTargetWidth);
			var cappedHeight = Mathf.Min(rawHeight, maxTargetHeight);

			var quantStep = 64;
			var targetWidth  = Mathf.Clamp(Mathf.CeilToInt((float)cappedWidth / quantStep) * quantStep, quantStep, maxTargetWidth);
			var targetHeight = Mathf.Clamp(Mathf.CeilToInt((float)cappedHeight / quantStep) * quantStep, quantStep, maxTargetHeight);

			targetWidth  = Mathf.Max(cbFactor, (targetWidth / cbFactor) * cbFactor);
			targetHeight = Mathf.Max(cbFactor, (targetHeight / cbFactor) * cbFactor);

			var lowW = targetWidth / cbFactor;
			var lowH = targetHeight / cbFactor;

			if (historyColorRT != null && (historyColorRT.width != targetWidth || historyColorRT.height != targetHeight))
			{
				if (targetWidth > historyColorRT.width || targetHeight > historyColorRT.height ||
				    targetWidth <= historyColorRT.width - 128 || targetHeight <= historyColorRT.height - 128)
				{
					RenderTexture.ReleaseTemporary(historyColorRT);
					RenderTexture.ReleaseTemporary(historyDepthRT);

					historyColorRT = null;
					historyDepthRT = null;
				}
			}

			bool historyValid = historyColorRT != null;

			var rayDescA     = new RenderTextureDescriptor(lowW, lowH, RenderTextureFormat.ARGBHalf, 0, 0) { sRGB = false };
			var rayDescB     = new RenderTextureDescriptor(lowW, lowH, RenderTextureFormat.RFloat, 0, 0)   { sRGB = false };

			var historyDescA = new RenderTextureDescriptor(targetWidth, targetHeight, RenderTextureFormat.ARGBHalf, 0, 0) { sRGB = false };
			var historyDescB = new RenderTextureDescriptor(targetWidth, targetHeight, RenderTextureFormat.RFloat, 0, 0)   { sRGB = false };

			var currentColorRT = RenderTexture.GetTemporary(rayDescA);
			var currentDepthRT = RenderTexture.GetTemporary(rayDescB);

			currentColorRT.filterMode = currentDepthRT.filterMode = FilterMode.Point;

			frameIndex++;
			var phase = CheckerPhase(frameIndex, cbFactor);
			var offsetX = phase % cbFactor;
			var offsetY = phase / cbFactor;
			accumFrames = historyValid ? Mathf.Min(accumFrames + 1, 256) : 0;

			Vector2 subPixelOffset;
			if (cbFactor > 1)
			{
				// Checkerboard sub-pixel center offset
				subPixelOffset = new Vector2(
					(offsetX + 0.5f - 0.5f * cbFactor) / targetWidth,
					(offsetY + 0.5f - 0.5f * cbFactor) / targetHeight
				);
			}
			else
			{
				// Halton (2, 3) sub-pixel jitter for standard TAA (Checkerboard == 1)
				int jitterIdx = (frameIndex % 16) + 1;
				subPixelOffset = new Vector2(
					(Halton(jitterIdx, 2) - 0.5f) / targetWidth,
					(Halton(jitterIdx, 3) - 0.5f) / targetHeight
				);
			}

			var cbOffset = new Vector4(
				subPixelOffset.x,
				subPixelOffset.y,
				targetWidth,
				targetHeight
			);
			var cbData = new Vector4(cbFactor, frameIndex & 1023, offsetX, offsetY);
			var accumData = new Vector4(accumFrames, historyValid ? 1f : 0f, lowW, lowH);

			clonedSettingsMaterial.SetVector(_SGT_CheckerboardOffset, cbOffset);
			clonedSettingsMaterial.SetVector(_SGT_CheckerboardData, cbData);
			clonedSettingsMaterial.SetVector(_SGT_AccumData, accumData);

			clonedSettingsMaterial.SetMatrix(_SGT_LocalToWorld, localToWorld);
			clonedSettingsMaterial.SetMatrix(_SGT_WorldToLocal, worldToLocal);
			clonedSettingsMaterial.SetVector(_SGT_CameraPos, finalCamera.transform.position);
			clonedSettingsMaterial.SetVector(_SGT_StepData, new Vector3(2.0f / stepCount, scaleStep, stepCount));
			clonedSettingsMaterial.SetFloat(_SGT_TAABlend, taa);
			clonedSettingsMaterial.SetVector(_SGT_AnimationData, GetAnimationData());
			clonedSettingsMaterial.SetVector(_SGT_VolumeSize, size);

			clonedSettingsMaterial.SetVector(_SGT_QuadCorner0, currentCorners[0]);
			clonedSettingsMaterial.SetVector(_SGT_QuadCorner1, currentCorners[1]);
			clonedSettingsMaterial.SetVector(_SGT_QuadCorner2, currentCorners[2]);
			clonedSettingsMaterial.SetVector(_SGT_QuadCorner3, currentCorners[3]);

			clonedSettingsMaterial.SetVector(_SGT_VolumeCenter, transform.position);
			clonedSettingsMaterial.SetFloat(_SGT_VolumeRadius, maxWorldRadius);

			RenderMRT(currentColorRT, currentDepthRT, 0);

			var newHistoryColorRT = RenderTexture.GetTemporary(historyDescA);
			var newHistoryDepthRT = RenderTexture.GetTemporary(historyDescB);

			newHistoryColorRT.filterMode = newHistoryDepthRT.filterMode = FilterMode.Bilinear;
			newHistoryColorRT.wrapMode = newHistoryDepthRT.wrapMode = TextureWrapMode.Clamp;

			clonedSettingsMaterial.SetTexture(_SGT_ColorMap, currentColorRT);
			clonedSettingsMaterial.SetTexture(_SGT_DepthMap, currentDepthRT);

			if (historyColorRT != null && historyDepthRT != null)
			{
				clonedSettingsMaterial.SetTexture(_SGT_OldColorMap, historyColorRT);
				clonedSettingsMaterial.SetTexture(_SGT_OldDepthMap, historyDepthRT);
				clonedSettingsMaterial.SetMatrix(_SGT_OldLocalToWorld, oldLocalToWorld);
				clonedSettingsMaterial.SetMatrix(_SGT_OldWorldToLocal, oldWorldToLocal);
				clonedSettingsMaterial.SetMatrix(_SGT_OldViewProj, oldViewProj);
				clonedSettingsMaterial.SetVector(_SGT_OldViewportRect, oldViewportRect);
				clonedSettingsMaterial.SetVector(_SGT_OldCameraPos, oldWorldCameraPos);

				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner0, oldQuadCorner0);
				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner1, oldQuadCorner1);
				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner2, oldQuadCorner2);
				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner3, oldQuadCorner3);
			}
			else
			{
				clonedSettingsMaterial.SetTexture(_SGT_OldColorMap, currentColorRT);
				clonedSettingsMaterial.SetTexture(_SGT_OldDepthMap, currentDepthRT);
				clonedSettingsMaterial.SetMatrix(_SGT_OldLocalToWorld, localToWorld);
				clonedSettingsMaterial.SetMatrix(_SGT_OldWorldToLocal, worldToLocal);
				clonedSettingsMaterial.SetMatrix(_SGT_OldViewProj, currentViewProj);
				clonedSettingsMaterial.SetVector(_SGT_OldViewportRect, currentViewportRect);
				clonedSettingsMaterial.SetVector(_SGT_OldCameraPos, finalCamera.transform.position);

				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner0, currentCorners[0]);
				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner1, currentCorners[1]);
				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner2, currentCorners[2]);
				clonedSettingsMaterial.SetVector(_SGT_OldQuadCorner3, currentCorners[3]);
			}

			RenderMRT(newHistoryColorRT, newHistoryDepthRT, 1);

			RenderTexture.ReleaseTemporary(currentColorRT);
			RenderTexture.ReleaseTemporary(currentDepthRT);

			if (Application.isPlaying)
			{
				if (historyColorRT != null) RenderTexture.ReleaseTemporary(historyColorRT);
				if (historyDepthRT != null) RenderTexture.ReleaseTemporary(historyDepthRT);
			}

			historyColorRT = newHistoryColorRT;
			historyDepthRT = newHistoryDepthRT;

			oldLocalToWorld   = localToWorld;
			oldWorldToLocal   = worldToLocal;
			oldViewProj       = currentViewProj;
			oldViewportRect   = currentViewportRect;
			oldWorldCameraPos = finalCamera.transform.position;

			oldQuadCorner0 = currentCorners[0];
			oldQuadCorner1 = currentCorners[1];
			oldQuadCorner2 = currentCorners[2];
			oldQuadCorner3 = currentCorners[3];

			if (historyColorRT != null && historyDepthRT != null)
			{
				var sphereMesh    = GetSphereMesh();
				var objectToWorld = localToWorld * Matrix4x4.Scale(Vector3.one * 2.0f);

				properties.SetMatrix(_SGT_LocalToWorld, localToWorld);
				properties.SetMatrix(_SGT_WorldToLocal, worldToLocal);
				properties.SetTexture(_SGT_ColorMap, historyColorRT);
				properties.SetTexture(_SGT_DepthMap, historyDepthRT);
				properties.SetFloat(_SGT_DepthFade, depthFade);

				var matToRead = clonedSettingsMaterial != null ? clonedSettingsMaterial : settingsMaterial;
				if (matToRead.HasProperty(_SGT_Color)) 
				{
					properties.SetColor(_SGT_Color, matToRead.GetColor(_SGT_Color));
				}

				bounds = new Bounds(transform.position, worldScale * radius * 2.0f);

				properties.SetMatrix(_SGT_ObjectToWorld, objectToWorld);
				properties.SetMatrix(_SGT_WorldToObject, objectToWorld.inverse);
				properties.SetVector(_SGT_OldViewportRect, currentViewportRect);

				bounds = ScaleToFarClipPlane(bounds, finalCamera);

				Graphics.DrawMeshInstancedProcedural(sphereMesh, 0, surfaceMaterial, bounds, 1, properties, UnityEngine.Rendering.ShadowCastingMode.Off, false, gameObject.layer, null);
			}
		}
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Volumetrics
{
	using UnityEditor;
	using CW.Common;

	[CanEditMultipleObjects]
	[CustomEditor(typeof(SgtVolumeRenderer))]
	public class SgtVolumeRenderer_Editor : CwEditor
	{
		protected override void OnInspector()
		{
			SgtVolumeRenderer tgt; SgtVolumeRenderer[] tgts; GetTargets(out tgt, out tgts);

			Draw("observer", "The camera the volumetric object will be rendered from.\n\nNone/null = Main Camera.");
			BeginError(Any(tgts, t => t.SurfaceMaterial == null));
				Draw("surfaceMaterial", "The Material used to render the outer bounds of the volumetric object.");
			EndError();
			BeginError(Any(tgts, t => t.SettingsMaterial == null));
				Draw("settingsMaterial", "The Material containing the blit shader and its visual settings.");
			EndError();

			Separator();

			Draw("size", "The size of the volumetric object in local space.");
			Draw("radius", "The radius of the volumetric object in local space.");
			Draw("depthFade", "The volumetric object will fade with foreground objects by this distance in world space.");
			
			Separator();

			Draw("stepCount", "How many samples to take through the volume.");
			Draw("scaleStep", "The ray march step distance increase per step.");
			Draw("downscale", "The downscale factor for the RenderTexture (1 = full screen, 2 = half screen, 3 = one third, etc.).");
			Draw("checkerboard", "The checkerboard factor for temporal ray marching (1 = off, 2 = 2x2 over 4 frames, 3 = 3x3 over 9 frames, etc.).");
			Draw("taa", "The strength of the temporal anti-aliasing smoothing.", "TAA");
		}
	}
}
#endif
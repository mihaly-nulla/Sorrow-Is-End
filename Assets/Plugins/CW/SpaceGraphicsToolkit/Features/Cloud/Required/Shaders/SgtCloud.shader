//<sss_checksum>61617FBB</sss_checksum>
Shader "Space Graphics Toolkit/Cloud"
{
	Properties
	{
		[HideInInspector] _SGT_CloudDetail("_MinStep", Vector) = (0,0,0,0)
		[HideInInspector] _SGT_CloudDensity("Density", Range(0, 100000)) = 1

		[HideInInspector] _SGT_CloudSize("", Vector) = (0,0,0,0)
		[HideInInspector] _SGT_CloudCullAltitude("", Float) = 0
		[HideInInspector] _SGT_CloudColor("", Color) = (0,0,0,0)
		[HideInInspector] _SGT_CloudLightDensity("", Float) = 0

		[Header(ERODE)]
		[KeywordEnum(Off, Layered, Stochastic)] _SGT_Erode ("	", Float) = 0
		[NoScaleOffset] _SGT_ErodeTex("	Tex", 3D) = "" {}
		[HideInInspector] [NoScaleOffset] _SGT_ErodeNoiseTex("", 3D) = "" {}
		[HideInInspector] _SGT_ErodeData("", Vector) = (0,0,0,0)
		
		[Header(ALBEDO)]
		[Toggle(_SGT_ALBEDO)] _SGT_Albedo("	Enable", Float) = 0
		
		[Header(SHADOW)]
		[Toggle(_SGT_SHADOW)] _SGT_Shadow("	Enable", Float) = 0
	
		[Header(LIGHTING)]
		[Toggle(_SGT_LIGHTING)] _SGT_Lighting("	Enable", Float) = 0

		[Header(CROSS SECTION)]
		[KeywordEnum(None, Half, Wedge, Chunk)] _SGT_CrossSection(" ", Float) = 0
		_SGT_CrossSectionPlane1("	Plane 1 (XYZ Normal, W Dist)", Vector) = (1, 0, 0, 0)
		_SGT_CrossSectionPlane2("	Plane 2 (XYZ Normal, W Dist)", Vector) = (0, 1, 0, 0)
		_SGT_CrossSectionPlane3("	Plane 3 (XYZ Normal, W Dist)", Vector) = (0, 0, 1, 0)
	}
	SubShader
	{
		HLSLINCLUDE
			#pragma shader_feature_local _SGT_ERODE_OFF _SGT_ERODE_LAYERED _SGT_ERODE_STOCHASTIC
			#pragma shader_feature_local _SGT_ALBEDO
			#pragma shader_feature_local _SGT_SHADOW
			#pragma shader_feature_local _SGT_LIGHTING
			#pragma shader_feature_local _SGT_CROSSSECTION_NONE _SGT_CROSSSECTION_HALF _SGT_CROSSSECTION_WEDGE _SGT_CROSSSECTION_CHUNK
			#pragma multi_compile __ CW_COMPRESS_POSITIONS

			#define _SSS_URP 1

			#include "SgtCloud.cginc"
			#include "../../../Volumetrics/Required/Shaders/SgtErode.cginc"

			sampler2D _SGT_CloudCoverageTex;
			float2    _SGT_CloudCoverageSize;

			float4 _SGT_Jitter;       // x, y
			float4 _SGT_Checkerboard; // x, y, cb

			float4 _SGT_CloudSize;
			float2 _SGT_CloudCullStrength;
			float4 _SGT_CloudColor;
			float4 _SGT_CloudColor2;
			float3 _SGT_CloudWindOffset;
			float3 _SGT_CloudScatteringColor;
			float4 _SGT_CloudAmbientTint;

			float  _SGT_CloudDensity;
			float4 _SGT_CloudDetail;
			float  _SGT_CloudOpacity;

			float4x4 _SGT_WorldToCloud;
			float4x4 _SGT_CloudToWorld;
			float3   _SGT_CloudCamPos;
			float4x4 _SGT_CamToCloud;
			float3   _SGT_SkyCamPos;
			float4x4 _SGT_CamToSky;
			float    _SGT_UseCameraProxy;

			float4   _SGT_CloudsBiasK;
			float4   _SGT_CloudsRise0;
			float4   _SGT_CloudsRise1;
			float4   _SGT_CloudsFall0;
			float4   _SGT_CloudsFall1;
			float4   _SGT_CloudsDensities;
			float4   _SGT_CloudsBounds0;
			float4   _SGT_CloudsBounds1;
			float4   _SGT_CloudsBrightness0;
			float4   _SGT_CloudsBrightness1;
			float4   _SGT_CloudsSamples0;
			float4   _SGT_CloudsSamples1;
			float4x4 _SGT_CloudsSampleChannels;
			float4x4 _SGT_CloudsErodeChannels;
			float4   _SGT_CloudsErodeOffsets;
			float4   _SGT_CloudLongShadow;

			float4 _SGT_CloudRenderSize;

			float4 _SGT_CloudShadowData;

			float4 _SGT_CloudLightningPos[16]; 
			float4 _SGT_CloudLightningCol[16];
			float4 _SGT_CloudLightningMask;
			float4 _SGT_CloudLightningData;

			struct a2v
			{
				float4 vertex : POSITION;
			};

			struct v2f
			{
				float4 pos          : SV_POSITION;
				float3 worldPos     : TEXCOORD0;
				float3 viewPosition : TEXCOORD1;
			};

			struct CloudSample
			{
				float3 color;
				float4 weights;
				float  density;
				float  erodeOffset;
			};

			float4 SGT_CloudHeightDensity(float h, float off)
			{
				float4 h4 = saturate(h);
				h4 /= (_SGT_CloudsBiasK * (1.0 - h4) + 1.0); // Schlick Bias Warp per layer
				return smoothstep(_SGT_CloudsRise0, _SGT_CloudsRise1, h4) * (smoothstep(_SGT_CloudsFall0, _SGT_CloudsFall1, h4) + off) * _SGT_CloudsDensities;
			}

			CloudSample SGT_SampleCloud(float3 p, float off, float lod)
			{
				float2 uv       = SGT_DirectionToEquirectangular(p);
				float4 coverage = tex2Dlod(_SGT_CloudCoverageTex, float4(uv, 0.0, lod));
				float  height01 = saturate((length(p) - _SGT_CloudSize.w) * _SGT_CloudSize.y);

				CloudSample o;
				#if _SGT_ALBEDO
					o.color       = _SGT_CloudColor.xyz * coverage.xyz;
					o.density     = height01 * coverage.w;
					o.weights     = float4(1.0, 0.0, 0.0, 0.0);
					o.erodeOffset = 0.0;
				#else
					float4 heightDensities   = SGT_CloudHeightDensity(height01, off);
					float4 pickedCoverage    = mul(_SGT_CloudsSampleChannels, coverage);
					float4 remappedCoverage  = saturate((pickedCoverage - _SGT_CloudsSamples0) * _SGT_CloudsSamples1);
					float4 layerDensities    = remappedCoverage * heightDensities;
					float  totalDensity      = saturate(dot(layerDensities, 1.0));
					float4 layerWeights      = layerDensities / max(0.0001, totalDensity);
					float4 layerT            = 1.0 - saturate((height01 - _SGT_CloudsBounds0) / max(0.0001, _SGT_CloudsBounds1 - _SGT_CloudsBounds0));
					float4 layerBrightnesses = lerp(_SGT_CloudsBrightness0, _SGT_CloudsBrightness1, 1.0 - layerT * layerT);
					float  finalBrightness   = dot(layerBrightnesses, layerWeights);
					float  totalCoverage     = saturate(dot(coverage, 1.0));

					o.color       = lerp(_SGT_CloudColor.xyz, _SGT_CloudColor2.xyz, totalCoverage) * finalBrightness;
					o.weights     = layerWeights;
					o.density     = totalDensity;
					o.erodeOffset = dot(_SGT_CloudsErodeOffsets * remappedCoverage, layerWeights);
				#endif
				return o;
			}

			void Vert(a2v v, out v2f o)
			{
				float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
				o.worldPos      = worldPos.xyz;
				o.viewPosition  = mul((float3x3)UNITY_MATRIX_V, worldPos.xyz - _WorldSpaceCameraPos);

				#if CW_COMPRESS_POSITIONS
					if (_SGT_UseCameraProxy < 0.5)
					{
						float worldRadius = length(unity_ObjectToWorld._m00_m10_m20) * 0.5f;
						float ratio;
						worldPos.xyz = SSS_CompressWorld(worldPos.xyz, unity_ObjectToWorld._m03_m13_m23, worldRadius, ratio);
						v.vertex     = mul(unity_WorldToObject, worldPos);
					}
				#endif

				float4 clipPos = UnityObjectToClipPos(v.vertex);
				clipPos.xy    += _SGT_Jitter.xy * clipPos.w;
				o.pos          = clipPos;
			}

			float SGT_CoreChordTau(float o2, float od, float r2, float invR3, float a, float b)
			{
				return max(0.0, ((r2 - o2) * (b - a) - od * (b * b - a * a) - (b * b * b - a * a * a) / 3.0) * invR3);
			}

			void SGT_MarchSegment(float3 rayPos, float3 rayDir, float2 rayDst, inout float4 c, inout float2 d, float dither, float3 lightStep, float segTrans, float stepSize)
			{
				float3 eyePos = rayPos;
				float3 mid    = rayPos + rayDir * (rayDst.x + rayDst.y) * 0.5f;

				#if _SGT_LIGHTING
					float3 lightDir = normalize(lightStep);
				#else
					float3 lightDir = normalize(mid);
				#endif

				float  mu           = dot(rayDir, lightDir);
				float  powderWeight = (0.5 + 0.5 * mu) * _SGT_CloudShadowData.w;
				float  off          = rayDst.x;
				float  t            = 0.0f;
				float4 segC         = float4(0.0f, 0.0f, 0.0f, 1.0f);
				float2 segD         = 0.0f;

				rayPos += rayDir * off;
				rayDst -= off;

				#if _SGT_SHADOW
					float shadowStrScale = 10000.0 * _SGT_CloudLongShadow.y;
				#endif

				[loop]
				for (int s = 0; s < 250 && t < rayDst.y && (c.w * segC.w) > __SGT_MARCH_CUTOFF; s++)
				{
					float  len     = min(stepSize, rayDst.y - t);
					float  sampleT = min(t + stepSize * dither, rayDst.y);
					float3 pos     = rayPos + rayDir * sampleT;

					CloudSample cloud = SGT_SampleCloud(pos, 0.0, 0.0);

					float distToGeo  = rayDst.y - t;
					float fadeWindow = max(0.001f, stepSize);
					float edgeFade   = saturate(distToGeo / fadeWindow);

					cloud.density *= edgeFade;

					if (cloud.density > 1e-4)
					{
						float3 noisePos = (pos + _SGT_CloudWindOffset) * _SGT_ErodeTiling;
						SGT_Erode(eyePos, pos, noisePos, cloud.density, mul(_SGT_CloudsErodeChannels, cloud.weights), cloud.erodeOffset, 0);

						if (cloud.density > 1e-4)
						{
							#if _SGT_SHADOW
								float r = length(pos);
								#if !_SGT_LIGHTING
									lightDir = pos / r;
								#endif
								float3 hitDistances = SGT_SphereTest(pos, lightDir, _SGT_CloudLongShadow.x);
								float  stepDist     = max(hitDistances.y, 0.0);
								float  shadowStr    = saturate((_SGT_CloudLongShadow.x - r) * shadowStrScale);
								float  sunUp        = dot(pos / r, lightDir);
								float  horizonFade  = saturate((sunUp + 0.08) * 12.0);
								float  shadowLod    = (1.0 - smoothstep(0.0, 0.2, sunUp)) * 3.0;
								CloudSample shadow  = SGT_SampleCloud(pos + lightDir * stepDist, _SGT_CloudShadowData.x, shadowLod);

								cloud.color *= exp(-shadow.density * shadowStr * horizonFade);
							#endif

							float  beer       = exp(-cloud.density * len * _SGT_CloudDensity);
							float  beersLaw   = 1.0 - beer;
							float  powderTerm = beersLaw * 2.0 * (1.0 - beer * beer);
							float3 luminance  = cloud.color * lerp(beersLaw, powderTerm, powderWeight);

							segD     += float2(off + t, 1.0) * beersLaw * segC.w;
							segC.rgb += luminance * segC.w;
							segC.w   *= beer;
						}
					}

					t        += stepSize;
					stepSize *= _SGT_CloudDetail.y;
				}

				float segAlpha = (1.0 - segC.w) * segTrans;
				d     += segD * segTrans * c.w;
				c.rgb += segC.rgb * segTrans * c.w;
				c.w   *= (1.0 - segAlpha);
			}

			void SGT_March(float3 rayPos, float3 rayDir, float3 outerHit, float3 innerHit, float tStart, float tEnd, float cutStart, float cutEnd, out float4 outColor, out float outDepth, float dither, float stepSize, float3 coreData)
			{
				outColor = 0.0f;
				outDepth = 0.0f;

				#if _SGT_LIGHTING
					float3 lightDir = normalize(mul(_SGT_WorldToCloud, float4(_SGT_LightDirection[0].xyz, 0.0f)).xyz);
				#else
					float3 lightDir = float3(0.0f, 1.0f, 0.0f);
				#endif

				float4 c = float4(0.0f, 0.0f, 0.0f, 1.0f);
				float2 d = 0.0f;

				outerHit.xy = clamp(outerHit.xy, tStart, tEnd);
				innerHit.xy = clamp(innerHit.xy, tStart, tEnd);

				if (outerHit.z > 0.0f)
				{
					float3 lightStep = lightDir * _SGT_CloudShadowData.x;
					float2 v1 = innerHit.z > 0.0f ? innerHit.xy : float2(1e20, 1e20);
					float2 v2 = cutStart < cutEnd ? float2(cutStart, cutEnd) : float2(1e20, 1e20);

					if (v2.x < v1.x) { float2 temp = v1; v1 = v2; v2 = temp; }

					float2 intervals[3];
					int    count    = 0;
					float  curStart = outerHit.x, curEnd = outerHit.y;

					if (v1.x <= curEnd && v1.y >= curStart)
					{
						if (v1.x > curStart) intervals[count++] = float2(curStart, v1.x);
						curStart = max(curStart, v1.y);
					}

					if (v2.x <= curEnd && v2.y >= curStart)
					{
						if (v2.x > curStart) intervals[count++] = float2(curStart, v2.x);
						curStart = max(curStart, v2.y);
					}

					if (curStart < curEnd) intervals[count++] = float2(curStart, curEnd);

					for (int j = 0; j < 3; j++)
					{
						if (j >= count) break;

						float segTrans = 1.0;
						if (coreData.z < 1.0 && intervals[j].y > coreData.x)
						{
							if (intervals[j].x >= coreData.y)
							{
								segTrans = coreData.z;
							}
							else
							{
								float midT = 0.5 * (intervals[j].x + intervals[j].y);
								float u    = saturate((midT - coreData.x) / max(1e-5, coreData.y - coreData.x));
								segTrans   = pow(max(1e-6, coreData.z), u);
							}
						}

						SGT_MarchSegment(rayPos, rayDir, intervals[j], c, d, dither, lightStep, segTrans, stepSize);
					}
				}

				if (c.w >= 1.0 - __SGT_CUTOFF) discard;

				float cloudHitDist = d.x / max(0.00001f, d.y);
				float cloudToWorldScale = length(mul(_SGT_CloudToWorld, float4(rayDir, 0.0f)).xyz);

				outColor.rgb = c.rgb;
				outColor.a   = 1.0 - c.w;
				outDepth     = cloudHitDist * cloudToWorldScale;
				outColor     = saturate((outColor - __SGT_CUTOFF) / (1.0 - 2.0 * __SGT_CUTOFF));
			}
		ENDHLSL

		Pass // Main 0
		{
			Blend One Zero, One Zero
			Cull Front
			ZWrite Off

			HLSLPROGRAM
			#pragma vertex Vert
			#pragma fragment Frag

			struct f2a
			{
				float4 color : SV_TARGET0;
				float4 depth : SV_TARGET1;
			};

			float SGT_Scattering(float cosTheta, float density)
			{
				float  gBase = lerp(0.88, 0.76, density);
				float4 g     = float4(-0.12, gBase * 0.45, gBase * 0.82, gBase);
				float4 w     = lerp(float4(0.01, 0.05, 0.18, 0.76), float4(0.04, 0.10, 0.22, 0.64), density);
				w *= rcp(dot(w, 1.0));

				float4 k     = 1.55 * g - 0.55 * g * g * g;
				float4 denom = max(1e-3, 1.0 + k * cosTheta);
				float4 phase = pow((1.0 - k * k) / (denom * denom), 1.15);

				return dot(phase, w) * density;
			}

			void SGT_ContributeLightning(float3 cloudPos, inout float4 color)
			{
				int    lightningCount = (int)_SGT_CloudLightningData.x;
				float3 lightningTotal = 0.0;

				for (int i = 0; i < lightningCount; i++)
				{
					float distNorm = saturate(distance(cloudPos, _SGT_CloudLightningPos[i].xyz) * _SGT_CloudLightningPos[i].w);
					float window   = saturate(1.0 - distNorm * distNorm);
					lightningTotal += _SGT_CloudLightningCol[i].rgb * (exp(-distNorm * 5.0) * window * window);
				}

				float detail = dot(tex3Dlod(_SGT_ErodeTex, float4(cloudPos * _SGT_CloudLightningData.y, 0.0)), _SGT_CloudLightningMask);

				#if _SSS_HDRP && !_SSS_NO_DERIVATIVES
					lightningTotal *= 25000.0;
				#endif

				color.xyz += lightningTotal * color.w * lerp(1.0, detail, _SGT_CloudLightningData.z);
			}

			void Frag(v2f i, out f2a o)
			{
				float3 worldPos    = _WorldSpaceCameraPos;
				float3 worldDir    = normalize(i.worldPos - _WorldSpaceCameraPos);
				float  worldMax    = distance(worldPos, i.worldPos);
				float  linearScale = length(i.viewPosition.xyz / i.viewPosition.z);

				float2 pixelPos    = floor(i.pos.xy);
				float2 blockOrigin = pixelPos * _SGT_Checkerboard.z + 0.5;
				float2 screenUV    = (pixelPos * _SGT_Checkerboard.z + _SGT_Checkerboard.xy + 0.5) * _SGT_FullSize.zw;

				if (unity_OrthoParams.w == 1.0) SGT_Ortho(i.worldPos, worldPos, worldDir);

				float worldEyeDepth = 0.0;
				for (int y = -1; y <= (int)_SGT_Checkerboard.z; y++)
				for (int x = -1; x <= (int)_SGT_Checkerboard.z; x++)
				{
					worldEyeDepth = max(worldEyeDepth, SGT_GetLinearEyeDepth((blockOrigin + float2(x, y)) * _SGT_FullSize.zw));
				}

				worldEyeDepth *= linearScale;
				worldEyeDepth += (worldEyeDepth < _SGT_Volumetrics_NearClip) * worldMax;

				#if CW_COMPRESS_POSITIONS
					worldEyeDepth = SSS_ElongateDistance(SSS_DecompressWorldDist(worldEyeDepth));
				#endif

				float3 rayPos        = _SGT_CloudCamPos;
				float3 ocam          = _SGT_SkyCamPos;
				float3 cloudDirVec   = mul(_SGT_CamToCloud, float4(worldDir, 0.0)).xyz;
				float3 skyDirVec     = mul(_SGT_CamToSky,   float4(worldDir, 0.0)).xyz;
				float  worldToCloud  = length(cloudDirVec);
				float  skyScale      = length(skyDirVec);
				float  skyToCloud    = worldToCloud / max(1e-18, skyScale);
				float3 rayDir        = cloudDirVec / max(1e-18, worldToCloud);
				float3 odir          = skyDirVec / max(1e-18, skyScale);
				float  rayMax        = (_SGT_UseCameraProxy > 0.5) ? 1e20 : (worldMax * worldToCloud);
				float  raySceneDepth = worldEyeDepth * worldToCloud;

				float tCutStart = 1e20, tCutEnd = 1e20;
				float inCutout  = 0.0;

				#if !_SGT_CROSSSECTION_NONE
					float4 planes[3] = { _SGT_CrossSectionPlane1, _SGT_CrossSectionPlane2, _SGT_CrossSectionPlane3 };
					#if _SGT_CROSSSECTION_HALF
						int planeCount = 1;
					#elif _SGT_CROSSSECTION_WEDGE
						int planeCount = 2;
					#else
						int planeCount = 3;
					#endif

					tCutStart = -1e20;
					tCutEnd   =  1e20;

					for (int p = 0; p < planeCount; p++)
					{
						float tMin, tMax;
						SGT_GetPlaneVoidInterval(ocam, odir, planes[p], tMin, tMax);
						tCutStart = max(tCutStart, tMin);
						tCutEnd   = min(tCutEnd,   tMax);
					}

					if (tCutStart < tCutEnd && tCutEnd > 0.0)
					{
						inCutout  = step(tCutStart, 0.0);
						tCutStart = max(0.0, tCutStart) * skyToCloud;
						tCutEnd   = tCutEnd * skyToCloud;
					}
					else
					{
						tCutStart = tCutEnd = 1e20;
					}
				#endif

				// Cloud-space entry distance into the [_SGT_Size.w, _SGT_Size.z] cloud shell
				float  camR       = length(rayPos);
				float3 outerHit   = SGT_SphereTest(rayPos, rayDir, _SGT_CloudSize.z);
				float3 innerHit   = SGT_SphereTest(rayPos, rayDir, _SGT_CloudSize.w);
				float  aboveTop   = step(_SGT_CloudSize.z, camR);
				float  belowBase  = step(camR, _SGT_CloudSize.w);
				float  topEntry   = lerp(1e20, max(0.0, outerHit.x), step(0.0, outerHit.z) * step(0.0, outerHit.y));
				float  tEntry     = aboveTop * topEntry + belowBase * max(0.0, innerHit.y);
				float  entryInCut = step(tCutStart, tEntry) * step(tEntry, tCutEnd);

				// Early out if solid geometry is in front of the cloud shell (unless inside a cross-section cutout)
				if (raySceneDepth < tEntry && entryInCut < 0.5)
				{
					discard;
				}

				// Clamp maximum march distance to the scene depth
				rayMax = min(rayMax, raySceneDepth);

				float eyeAlt01     = saturate((camR - _SGT_CloudSize.w) * _SGT_CloudSize.y);
				float cullStrength = lerp(_SGT_CloudCullStrength.x, _SGT_CloudCullStrength.y, max(eyeAlt01, inCutout));

				// Soft gas-giant core occupying the interior [_SGT_Size.w] below the cloud shell
				float coreRadius    = _SGT_CloudSize.w;
				float coreNearCloud = max(0.0, innerHit.x);
				float coreFarCloud  = max(0.0, innerHit.y);
				float coreVis       = 1.0;

				if (innerHit.z > 0.0 && innerHit.y > 0.0 && coreRadius > 0.0001 && cullStrength > 0.0001)
				{
					float seg1A = coreNearCloud;
					float seg1B = min(coreFarCloud, tCutStart);
					float seg2A = max(coreNearCloud, tCutEnd);
					float seg2B = coreFarCloud;

					float o2    = dot(rayPos, rayPos);
					float od    = dot(rayPos, rayDir);
					float r2    = coreRadius * coreRadius;
					float invR3 = rcp(r2 * coreRadius);

					float tauUnit = 0.0;
					if (seg1B > seg1A) tauUnit += SGT_CoreChordTau(o2, od, r2, invR3, seg1A, seg1B);
					if (seg2B > seg2A) tauUnit += SGT_CoreChordTau(o2, od, r2, invR3, seg2A, seg2B);

					float coreTransmittance = exp(-tauUnit * cullStrength);
					coreVis = saturate((coreTransmittance - __SGT_MARCH_CUTOFF) / (1.0 - __SGT_MARCH_CUTOFF));

					if (coreVis <= 0.0)
					{
						rayMax = min(rayMax, (seg2B > seg2A) ? seg2B : seg1B);
					}
				}

				float4 color    = 0.0;
				float  depth    = 0.0;
				float  dither   = SGT_DitherBlue(screenUV);
				float3 coreData = float3(coreNearCloud, coreFarCloud, coreVis);

				SGT_March(rayPos, rayDir, outerHit, innerHit, 0.0, rayMax, tCutStart, tCutEnd, color, depth, dither, _SGT_CloudDetail.x, coreData);

				if (color.a <= 0.0001 || depth <= 0.0001)
				{
					o.color = 0.0;
					o.depth = 0.0;
					return;
				}

				float3 worldHit      = worldPos + worldDir * depth;
				float3 skyHit        = ocam + odir * (depth * skyScale);
				float3 cloudHit      = rayPos + rayDir * (depth * worldToCloud);
				float3 scatterFactor = color.w * (1.0 - color.w) * _SGT_CloudScatteringColor;

				#if _SSS_HDRP
					float hdrpScale = 0.25;
				#else
					float hdrpScale = 1.0;
				#endif

				#if _SGT_LIGHTING
					float3 sunDir     = normalize(mul(_SGT_WorldToSky, float4(_SGT_LightDirection[0].xyz, 0.0)).xyz);
					float3 lighting   = 0.0;
					float3 scattering = 0.0;

					for (int j = 0; j < _SGT_LightCount; j++)
					{
						float cosTheta = dot(-worldDir, _SGT_LightDirection[j].xyz);
						lighting      += _SGT_LightColor[j].xyz;
						scattering    += _SGT_LightColor[j].xyz * SGT_Scattering(cosTheta, color.w);
					}

					color.xyz = color.xyz * lighting * hdrpScale + scattering * scatterFactor;
				#else
					float3 sunDir      = normalize(skyHit);
					float3 lighting    = 1.0;
					float3 worldSunDir = normalize(mul(_SGT_SkyToWorld, float4(sunDir, 0.0)).xyz);
					float3 scattering  = SGT_Scattering(dot(-worldDir, worldSunDir), color.w);

					color.xyz = (color.xyz + scattering * scatterFactor) * hdrpScale;
				#endif

				float3 ambientLighting = _SGT_AmbientColor.xyz * _SGT_CloudAmbientTint.xyz * hdrpScale;
				float4 skyColor        = SGT_SimpleAtmosphere(worldPos, worldHit, 1.0, 1.0);

				color.xyz *= SGT_AtmosphereColor(skyHit, sunDir, dither) + ambientLighting;
				color.xyz  = lerp(color.xyz, skyColor.xyz * lighting * color.w, skyColor.w);

				SGT_ContributeLightning(cloudHit, color);

				o.color = color;
				o.depth = float4(depth, 0.0, 0.0, 1.0);
			}
			ENDHLSL
		} // Main 0
	}
}

Shader "Hidden/SgtOcean"
{
	Properties
	{
	}
	SubShader
	{
		Tags { "RenderType"="Opaque" }
		LOD 100

		Pass
		{
			Cull Off
			ZWrite On

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#pragma multi_compile_instancing
			#pragma instancing_options procedural:SetupOceanInstancing
			#pragma multi_compile_local _SGT_SHAPE_BOX _SGT_SHAPE_SPHERE
			#pragma multi_compile_local _SGT_DISPLACEMENT_OFF _SGT_DISPLACEMENT_ON
			#pragma multi_compile_local _SGT_CHOP_OFF _SGT_CHOP_ON
			#pragma multi_compile_local _SGT_RIPPLES_OFF _SGT_RIPPLES_ON
			#pragma multi_compile_local _SGT_WAVES_1 _SGT_WAVES_2 _SGT_WAVES_3
			#pragma multi_compile __ CW_COMPRESS_POSITIONS

			#if _SGT_WAVES_3
				#define SGT_OCEAN_WAVE_SKIP 1
			#elif _SGT_WAVES_2
				#define SGT_OCEAN_WAVE_SKIP 2
			#else
				#define SGT_OCEAN_WAVE_SKIP 3
			#endif

			#include "UnityCG.cginc"
			#include "../OceanShared.cginc"
			#include "../../../../../../Shared/SimpleOriginSystem/Scripts/PositionCompression.cginc"
			#include "../../../../Cloud/Required/Shaders/SgtWeather.cginc"

			float3   _SGT_WCam;
			float4x4 _SGT_OceanToWorld;
			float4x4 _SGT_WorldToOcean;

			float4   _SGT_OceanOrigins[128];
			float4   _SGT_OceanPositionsA[128];
			float4   _SGT_OceanPositionsB[128];
			float4   _SGT_OceanPositionsC[128];

			float4   _SGT_OceanWaveDataA[24];
			float4   _SGT_OceanWaveDataB[24];

			sampler3D _SGT_ChopTexture;
			float4x4  _SGT_ChopMatrixA;
			float4x4  _SGT_ChopMatrixB;
			float     _SGT_ChopBlend;
			float4    _SGT_ChopData;

			struct FFTDetail
			{
				float2 normal;
				float  foam;
			};

			float _SGT_RipplesStrength;

			struct a2v
			{
				float4 vertex : POSITION;

				UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct v2f
			{
				float4 position            : SV_POSITION;
				float3 objectSpacePosition : TEXCOORD0;
				float3 objectSpaceNormal   : TEXCOORD1;
				float3 objectSpaceTangent  : TEXCOORD2;
				float4 screenPos           : TEXCOORD3;
			};

			struct f2g
			{
				float4 normal   : SV_Target0;
				float  distance : SV_Target1;
			};

			void SGT_OceanComputeTangentFrame(float3 N, out float3 T, out float3 B)
			{
				if (N.z < -0.9999)
				{
					T = float3(0, -1, 0);
					B = float3(-1, 0, 0);
				}
				else
				{
					float a = 1.0 / (1.0 + N.z);
					float b = -N.x * N.y * a;
					T = float3(1.0 - N.x * N.x * a, b, -N.x);
					B = float3(b, 1.0 - N.y * N.y * a, -N.y);
				}
			}

			float SGT_OceanApplyWaves(
				inout float3 vertex,
				inout float3 normal,
				inout float3 tangent,
				inout float3 binormal,
				float2 normalDetail,
				float pixelSize)
			{
				float3 displacement = 0, gradient = 0;
				float3 N = normal, T = tangent, B = binormal;
				float  waveHeight = 0.0;

				#if _SGT_DISPLACEMENT_ON
					[unroll]
					for (int i = 0; i < 24; i += SGT_OCEAN_WAVE_SKIP)
					{
						float3 offset    = _SGT_OceanWaveDataA[i].xyz;
						float  period    = _SGT_OceanWaveDataA[i].w;
						float  fade      = saturate(1.0 - (pixelSize * period));
						float3 direction = _SGT_OceanWaveDataB[i].xyz;
						float  amplitude = _SGT_OceanWaveDataB[i].w * fade;
						float  phase     = dot(vertex - offset, direction) * period;

						float s, c;
						sincos(phase, s, c);

						waveHeight   += s * amplitude;
						displacement += N * (s * amplitude);
						gradient     += direction * (c * amplitude * period);
					}
				#endif

				float dhdT = dot(gradient, T) + normalDetail.x;
				float dhdB = dot(gradient, B) + normalDetail.y;

				float3 dPdT = T + dhdT * N;
				float3 dPdB = B + dhdB * N;

				normal   = normalize(cross(dPdT, dPdB));
				normal  *= sign(dot(normal, N));
				tangent  = normalize(dPdT);
				binormal = normalize(cross(normal, tangent));

				vertex  += displacement;
				return waveHeight;
			}

			float SGT_OceanBayer4x4(float2 screenPos)
			{
				uint2 p = uint2(screenPos * _ScreenParams.xy) % 4;
				float bayer[16] = { 0,  8,  2, 10, 12,  4, 14,  6, 3, 11,  1,  9, 15,  7, 13,  5 };
				return (bayer[p.x + p.y * 4] + 0.5) / 16.0;
			}

			void SetupOceanInstancing()
			{
				#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
					#ifdef unity_ObjectToWorld
						#undef unity_ObjectToWorld
					#endif
					#ifdef unity_WorldToObject
						#undef unity_WorldToObject
					#endif

					unity_ObjectToWorld = _SGT_OceanToWorld;
					unity_WorldToObject = _SGT_WorldToOcean;
				#endif
			}

			float2 SGT_Rotate2D(float2 v, float angle)
			{
				float s, c;
				sincos(angle, s, c);
				return float2(v.x * c - v.y * s, v.x * s + v.y * c);
			}

			FFTDetail SGT_SampleChopOctave(float2 baseUV, float octaveIdx, float timeZ, float lod, float seaState)
			{
				float  scale      = exp2(octaveIdx);
				float  angle      = octaveIdx * 1.13;
				float2 uv         = SGT_Rotate2D(baseUV, angle) / scale;

				// Half animation speed per octave (1.0, 0.5, 0.25, 0.125...)
				float  octSpeed   = exp2(-octaveIdx);
				float  localZ     = timeZ * octSpeed;

				float4 fft        = tex3Dlod(_SGT_ChopTexture, float4(uv, localZ, lod));
				float2 slope      = SGT_Rotate2D(fft.rg * 2.0 - 1.0, -angle);

				float  curv       = fft.b * 2.0 - 1.0;
				float  crestPinch = 1.0 + max(0.0, curv) * lerp(1.35, 3.8, seaState) - max(0.0, -curv) * (0.45 * seaState);
				slope            *= crestPinch;

				float  ampFade    = pow(0.88, octaveIdx);

				FFTDetail o;
				o.normal = slope * ampFade;
				o.foam   = fft.a * ampFade;
				return o;
			}

			FFTDetail SGT_OceanGetChopFFT(float3 wp, float dist, float3 objTangent, float3 objBinormal, float seaState)
			{
				float2 posA        = mul(_SGT_ChopMatrixA, float4(wp, 1.0)).xy;
				float2 posB        = mul(_SGT_ChopMatrixB, float4(wp, 1.0)).xy;

				float  chopScale   = rcp(max(length(_SGT_ChopMatrixA[0].xyz), 1e-5));
				float  maxOctave   = max(1.0, floor(_SGT_ChopData.z));
				float  octaveFloat = clamp(log2(max(dist / (chopScale * 2.0), 1.0)), 0.0, maxOctave);
				float  octaveIdx   = min(floor(octaveFloat), maxOctave - 1.0);
				float  octaveFrac  = saturate(octaveFloat - octaveIdx);

				float  lodA        = max(0.0, log2(max(dist / (chopScale * exp2(octaveIdx)       * 32.0), 1e-4)));
				float  lodB        = max(0.0, log2(max(dist / (chopScale * exp2(octaveIdx + 1.0) * 32.0), 1e-4)));

				FFTDetail a0       = SGT_SampleChopOctave(posA, octaveIdx,       _SGT_ChopData.y, lodA, seaState);
				FFTDetail a1       = SGT_SampleChopOctave(posA, octaveIdx + 1.0, _SGT_ChopData.y, lodB, seaState);

				FFTDetail b0       = SGT_SampleChopOctave(posB, octaveIdx,       _SGT_ChopData.y, lodA, seaState);
				FFTDetail b1       = SGT_SampleChopOctave(posB, octaveIdx + 1.0, _SGT_ChopData.y, lodB, seaState);

				float2 normA       = lerp(a0.normal, a1.normal, octaveFrac);
				float2 normB       = lerp(b0.normal, b1.normal, octaveFrac);

				float  foamA       = lerp(a0.foam,   a1.foam,   octaveFrac);
				float  foamB       = lerp(b0.foam,   b1.foam,   octaveFrac);

				float  farFade     = 1.0 - smoothstep(_SGT_ChopData.w * 0.6, _SGT_ChopData.w, dist);
				float  weight      = _SGT_ChopData.x * farFade;

				float3 gradA       = normalize(_SGT_ChopMatrixA[0].xyz) * normA.x + normalize(_SGT_ChopMatrixA[1].xyz) * normA.y;
				float3 gradB       = normalize(_SGT_ChopMatrixB[0].xyz) * normB.x + normalize(_SGT_ChopMatrixB[1].xyz) * normB.y;
				float3 gradO       = mul((float3x3)_SGT_WorldToOcean, lerp(gradA, gradB, _SGT_ChopBlend)) * weight * 1.75;

				FFTDetail o;
				o.normal = float2(dot(gradO, objTangent), dot(gradO, objBinormal));
				o.foam   = lerp(foamA, foamB, _SGT_ChopBlend) * saturate(weight * 1.35);
				return o;
			}

			void vert(a2v v, out v2f o)
			{
				UNITY_SETUP_INSTANCE_ID(v);

				float3 weights    = v.vertex.xyz;
				uint   batchIndex = 0;

				#ifdef UNITY_PROCEDURAL_INSTANCING_ENABLED
					batchIndex = unity_InstanceID;
				#endif

				float3 origin   = _SGT_OceanOrigins[batchIndex].xyz;
				float4 position = _SGT_OceanPositionsA[batchIndex] * weights.x + _SGT_OceanPositionsB[batchIndex] * weights.y + _SGT_OceanPositionsC[batchIndex] * weights.z;

				float  invRadius = 1.0 / max(_SGT_OceanRadius, 1e-5);
				float3 direction = normalize(position.xyz * invRadius + origin * invRadius);

				position.xyz += _SGT_OceanOffset + origin;

				#if _SGT_SHAPE_SPHERE
					float3 snappedPos  = direction * _SGT_OceanRadius + _SGT_OceanOffset;
					float3 worldApprox = mul(_SGT_OceanToWorld, float4(position.xyz, 1.0)).xyz;
					float  camDist     = distance(_SGT_WCam, worldApprox);

					float snapWeight = smoothstep(_SGT_OceanRadius * 0.01, _SGT_OceanRadius * 0.05, camDist);

					position.xyz = lerp(position.xyz, snappedPos, snapWeight);
				#endif

				v.vertex.xyz = position.xyz;

				float3 normal   = float3(0.0, 1.0,  0.0);
				float3 tangent  = float3(1.0, 0.0,  0.0);
				float3 binormal = float3(0.0, 0.0, -1.0);

				#if _SGT_SHAPE_SPHERE
					normal = direction;
					SGT_OceanComputeTangentFrame(normal, tangent, binormal);
				#endif

				o.objectSpacePosition = v.vertex.xyz;
				o.objectSpaceNormal   = normal;
				o.objectSpaceTangent  = tangent;

				SGT_OceanApplyWaves(v.vertex.xyz, normal, tangent, binormal, 0.0, 0.01);

				#if CW_COMPRESS_POSITIONS
					float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
					worldPos.xyz = SSS_CompressWorld(worldPos.xyz);
					v.vertex = mul(unity_WorldToObject, worldPos);
				#endif

				o.position  = UnityObjectToClipPos(v.vertex);
				o.screenPos = ComputeScreenPos(o.position);
			}

			void frag(v2f i, out f2g o, in bool isFrontFace : SV_IsFrontFace)
			{
				float3 worldSpacePositionD = mul(_SGT_OceanToWorld, float4(i.objectSpacePosition, 1.0)).xyz;
				float  camDist             = distance(_SGT_WCam, worldSpacePositionD);
				float  pixelSize           = length(fwidth(i.objectSpacePosition));
				float3 objectSpaceBinormal = cross(i.objectSpaceNormal, i.objectSpaceTangent);
				float2 detail              = 0.0;

				float  amplitude           = max(0.0, rcp(max(_SGT_OceanWaveInvAmplitude.x, 1e-4)) - 0.001);
				float  steepMult           = lerp(0.6, 1.5, _SGT_OceanWaveInvAmplitude.y);
				float  seaState            = saturate(sqrt(amplitude / 20.0) * steepMult);

				FFTDetail chopFFT = (FFTDetail)0;

				#if _SGT_CHOP_ON
					chopFFT = SGT_OceanGetChopFFT(worldSpacePositionD, camDist, i.objectSpaceTangent, objectSpaceBinormal, seaState);
					detail += chopFFT.normal;
				#endif

				#if _SGT_RIPPLES_ON
					detail += SGT_GetRipplesNormal(worldSpacePositionD, _SGT_WeatherRipplesData.x * _SGT_RipplesStrength * 1.5);
				#endif

				float3 baseObjectNormal   = normalize(i.objectSpaceNormal);
				float  waveHeight         = SGT_OceanApplyWaves(i.objectSpacePosition, i.objectSpaceNormal, i.objectSpaceTangent, objectSpaceBinormal, detail, pixelSize);

				float2 screenUV           = i.screenPos.xy / i.screenPos.w;
				float3 worldSpacePosition = mul(_SGT_OceanToWorld, float4(i.objectSpacePosition, 1.0)).xyz;
				float3 worldSpaceNormal   = normalize(mul((float3x3)_SGT_OceanToWorld, i.objectSpaceNormal));
				float  dist               = distance(_SGT_WCam, worldSpacePosition);
				float  mask               = step(_SGT_OceanFadeOpacity.y, SGT_OceanBayer4x4(screenUV));
				float  normHeight01       = saturate(waveHeight * _SGT_OceanWaveInvAmplitude.x * 0.5 + 0.5);

				// Pass raw FFT .w directly without extra multipliers
				float  waveFoam           = chopFFT.foam;
				float3 encodedNormal      = worldSpaceNormal * (1.0 + waveFoam);

				o.normal   = float4(encodedNormal * 0.25 + 0.5, normHeight01) * mask;
				o.distance = (isFrontFace ? dist : -dist) * mask;
			}
			ENDCG
		}
	}
}
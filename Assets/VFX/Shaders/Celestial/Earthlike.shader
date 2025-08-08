// Shader "Earth" convertido para Universal Render Pipeline
Shader "Celestial/Earthlike"
{
	Properties
	{
		[Header(Flat Terrain)]
		_ShoreLow("Shore Low", Color) = (0,0,0,1)
		_ShoreHigh("Shore High", Color) = (0,0,0,1)
		_FlatLowA("Flat Low A", Color) = (0,0,0,1)
		_FlatHighA("Flat High A", Color) = (0,0,0,1)

		_FlatLowB("Flat Low B", Color) = (0,0,0,1)
		_FlatHighB("Flat High B", Color) = (0,0,0,1)

		_FlatColBlend("Colour Blend", Range(0,3)) = 1.5
		_FlatColBlendNoise("Blend Noise", Range(0,1)) = 0.3
		_ShoreHeight("Shore Height", Range(0,0.2)) = 0.05
		_ShoreBlend("Shore Blend", Range(0,0.2)) = 0.03
		_MaxFlatHeight("Max Flat Height", Range(0,1)) = 0.5

		[Header(Steep Terrain)]
		_SteepLow("Steep Colour Low", Color) = (0,0,0,1)
		_SteepHigh("Steep Colour High", Color) = (0,0,0,1)
		_SteepBands("Steep Bands", Range(1, 20)) = 8
		_SteepBandStrength("Band Strength", Range(-1,1)) = 0.5

		[Header(Flat to Steep Transition)]
		_SteepnessThreshold("Steep Threshold", Range(0,1)) = 0.5
		_FlatToSteepBlend("Flat to Steep Blend", Range(0,0.3)) = 0.1
		_FlatToSteepNoise("Flat to Steep Noise", Range(0,0.2)) = 0.1

		[Header(Snowy Poles)]
		[Toggle()]
        _UseSnowyPoles("Use Poles", float) = 0
		_SnowCol("Snow Colour", Color) = (1,1,1,1)
		_SnowLongitude("Snow Longitude", Range(0,1)) = 0.8
		_SnowBlend("Snow Blend", Range(0, 0.2)) = 0.1
		_SnowSpecular("Snow Specular", Range(0,1)) = 1
		_SnowHighlight("Snow Highlight", Range(1,2)) = 1.2
		_SnowNoiseA("Snow Noise A", Range(0,10)) = 5
		_SnowNoiseB("Snow Noise B", Range(0,10)) = 4

		[Header(Noise)]
		[NoScaleOffset] _NoiseTex ("Noise Texture", 2D) = "white" {}
		_NoiseScale("Noise Scale", Float) = 1
		_NoiseScale2("Noise Scale2", Float) = 1

		[Header(Other)]
		_FresnelCol("Fresnel Colour", Color) = (1,1,1,1)
		_FresnelStrengthNear("Fresnel Strength Min", float) = 2
		_FresnelStrengthFar("Fresnel Strength Max", float) = 5
		_FresnelPow("Fresnel Power", float) = 2
		_Glossiness ("Smoothness", Range(0,1)) = 0.5
		_Metallic ("Metallic", Range(0,1)) = 0.0

		_TestParams ("Test Params", Vector) = (0,0,0,0)
	}

	SubShader
	{
		Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }
		LOD 200

		Pass
		{
			Name "ForwardLit"
			Tags { "LightMode"="UniversalForward" }

			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag

			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS
			#pragma multi_compile _ _MAIN_LIGHT_SHADOWS_CASCADE
			#pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
			#pragma multi_compile_fragment _ _SHADOWS_SOFT
            #pragma multi_compile_instancing
            #pragma multi_compile _ LIGHTMAP_ON

			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "../Includes/Triplanar.hlsl"
			#include "../Includes/Math.hlsl"

			CBUFFER_START(UnityPerMaterial)
				half4 _ShoreLow, _ShoreHigh, _FlatLowA, _FlatHighA, _FlatLowB, _FlatHighB;
                half4 _SteepLow, _SteepHigh, _SnowCol, _FresnelCol;
                half _FlatColBlend, _FlatColBlendNoise, _ShoreHeight, _ShoreBlend, _MaxFlatHeight;
                half _SteepBands, _SteepBandStrength, _SteepnessThreshold, _FlatToSteepBlend, _FlatToSteepNoise;
                half _UseSnowyPoles, _SnowLongitude, _SnowBlend, _SnowSpecular, _SnowHighlight, _SnowNoiseA, _SnowNoiseB;
                half _FresnelStrengthNear, _FresnelStrengthFar, _FresnelPow;
                half _Glossiness, _Metallic;
                float _NoiseScale, _NoiseScale2;
				float4 _TestParams;
			CBUFFER_END

			TEXTURE2D(_NoiseTex);
			SAMPLER(sampler_NoiseTex);

			float bodyScale;
			float2 heightMinMax;
			float oceanLevel;

			struct Attributes
			{
				float4 positionOS   : POSITION;
				float3 normalOS     : NORMAL;
				float4 tangentOS    : TANGENT;
				float4 uv           : TEXCOORD0;
                float2 uv1          : TEXCOORD1;
                UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			struct Varyings
			{
				float4 positionHCS  : SV_POSITION;
				float3 positionWS   : TEXCOORD0;
				float3 normalWS     : TEXCOORD1;
				float3 viewDirWS    : TEXCOORD2;
				float4 terrainData  : TEXCOORD3;
				float3 positionOS   : TEXCOORD4;
				half fresnel        : TEXCOORD5;
				float4 shadowCoord  : TEXCOORD6;
                float2 lightmapUV   : TEXCOORD7;
                UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			// A função vert é idêntica à do shader Alien, pois a lógica do Fresnel é a mesma.
			Varyings vert (Attributes IN)
			{
				Varyings OUT;
                UNITY_SETUP_INSTANCE_ID(IN);
                UNITY_TRANSFER_INSTANCE_ID(IN, OUT);
				ZERO_INITIALIZE(Varyings, OUT);
				
                VertexPositionInputs posInputs = GetVertexPositionInputs(IN.positionOS.xyz);
				OUT.positionHCS = posInputs.positionCS;
				OUT.positionWS = posInputs.positionWS;
				OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
				OUT.viewDirWS = GetWorldSpaceViewDir(OUT.positionWS);
				OUT.terrainData = IN.uv;
				OUT.positionOS = IN.positionOS.xyz;
				OUT.shadowCoord = GetShadowCoord(posInputs);

                #ifdef LIGHTMAP_ON
                    OUT.lightmapUV = IN.uv1 * unity_LightmapST.xy + unity_LightmapST.zw;
                #endif

				float3 bodyWorldCentre = float3(unity_ObjectToWorld[0][3], unity_ObjectToWorld[1][3], unity_ObjectToWorld[2][3]);
				float camRadiiFromSurface = (length(bodyWorldCentre - _WorldSpaceCameraPos.xyz) - bodyScale) / bodyScale;
				float fresnelT = saturate(camRadiiFromSurface);
				float3 viewDir = normalize(OUT.positionWS - _WorldSpaceCameraPos.xyz);
                float fresnelDot = dot(viewDir, normalize(OUT.normalWS));
				float fresStrength = lerp(_FresnelStrengthNear, _FresnelStrengthFar, fresnelT);
				OUT.fresnel = saturate(fresStrength * pow(max(0.0, 1.0 + fresnelDot), _FresnelPow));
				return OUT;
			}

			half4 frag (Varyings IN) : SV_Target
			{
                UNITY_SETUP_INSTANCE_ID(IN);
				IN.normalWS = normalize(IN.normalWS);
				IN.viewDirWS = normalize(IN.viewDirWS);

				// ======================================================================================
				// AQUI COMEÇA A LÓGICA PROCEDURAL PORTADA DA FUNÇÃO "surf" DO SHADER "Earth"
				// ======================================================================================

				float3 sphereNormal = normalize(IN.positionOS);
				float steepness = 1 - dot (sphereNormal, IN.normalWS);
				steepness = remap01(steepness, 0, 0.65);

				float terrainHeight = length(IN.positionOS);
				float shoreHeight = lerp(heightMinMax.x, 1, oceanLevel);
				float aboveShoreHeight01 = remap01(terrainHeight, shoreHeight, heightMinMax.y);
				float flatHeight01 = remap01(aboveShoreHeight01, 0, _MaxFlatHeight);

				float4 texNoise = triplanar(IN.positionOS, IN.normalWS, _NoiseScale, _NoiseTex, sampler_NoiseTex);
				float4 texNoise2 = triplanar(IN.positionOS, IN.normalWS, _NoiseScale2, _NoiseTex, sampler_NoiseTex);

				float flatColBlendWeight = Blend(0, _FlatColBlend, (flatHeight01-.5) + (texNoise.b - 0.5) * _FlatColBlendNoise);
				half3 flatTerrainColA = lerp(_FlatLowA.rgb, _FlatHighA.rgb, flatColBlendWeight);
				flatTerrainColA = lerp(flatTerrainColA, (_FlatLowA.rgb + _FlatHighA.rgb) / 2, texNoise.a);
				half3 flatTerrainColB = lerp(_FlatLowB.rgb, _FlatHighB.rgb, flatColBlendWeight);
				flatTerrainColB = lerp(flatTerrainColB, (_FlatLowB.rgb + _FlatHighB.rgb) / 2, texNoise.a);

				float biomeWeight = Blend(_TestParams.x, _TestParams.y, IN.terrainData.x);
				biomeWeight = Blend(0, _TestParams.z, IN.positionOS.x + IN.terrainData.x * _TestParams.x + IN.terrainData.y * _TestParams.y);
				half3 flatTerrainCol = lerp(flatTerrainColA, flatTerrainColB, biomeWeight);

				float shoreBlendWeight = 1-Blend(_ShoreHeight, _ShoreBlend, flatHeight01);
				half4 shoreCol = lerp(_ShoreLow, _ShoreHigh, remap01(aboveShoreHeight01, 0, _ShoreHeight));
				shoreCol = lerp(shoreCol, (_ShoreLow + _ShoreHigh) / 2, texNoise.g);
				flatTerrainCol = lerp(flatTerrainCol, shoreCol.rgb, shoreBlendWeight);

				float3 sphereTangent = normalize(float3(-sphereNormal.z, 0, sphereNormal.x));
				float3 normalTangent = normalize(IN.normalWS - sphereNormal * dot(IN.normalWS, sphereNormal));
				float banding = dot(sphereTangent, normalTangent) * .5 + .5;
				banding = (int)(banding * (_SteepBands + 1)) / _SteepBands;
				banding = (abs(banding - 0.5) * 2 - 0.5) * _SteepBandStrength;
				half3 steepTerrainCol = lerp(_SteepLow.rgb, _SteepHigh.rgb, aboveShoreHeight01 + banding);
				
				float flatBlendNoise = (texNoise2.r - 0.5) * _FlatToSteepNoise;
				float flatStrength = 1 - Blend(_SteepnessThreshold + flatBlendNoise, _FlatToSteepBlend, steepness);
				float flatHeightFalloff = 1 - Blend(_MaxFlatHeight + flatBlendNoise, _FlatToSteepBlend, aboveShoreHeight01);
				flatStrength *= flatHeightFalloff;
				
				half3 snowCol = 0;
				half snowWeight = 0;
				float snowLineNoise = IN.terrainData.y * _SnowNoiseA * 0.01 + (texNoise.b-0.5) * _SnowNoiseB * 0.01;
				snowWeight = Blend(_SnowLongitude, _SnowBlend, abs(IN.positionOS.y + snowLineNoise)) * _UseSnowyPoles;
				float snowSpeckle = 1 - texNoise2.g * 0.5 * 0.1;
				snowCol = _SnowCol.rgb * lerp (1, _SnowHighlight, aboveShoreHeight01 + banding) * snowSpeckle;

				half3 compositeCol = lerp(steepTerrainCol, flatTerrainCol, flatStrength);
				compositeCol = lerp(compositeCol, snowCol, snowWeight);
				compositeCol = lerp(compositeCol, _FresnelCol.rgb, IN.fresnel);

				float glossiness = dot(compositeCol, 1) / 3 * _Glossiness;
				glossiness = max(glossiness, snowWeight * _SnowSpecular);
				
				// VALORES FINAIS CALCULADOS
				half3 albedo_rgb = compositeCol;
				half smoothness = glossiness;
				half metallic = _Metallic;

				// ======================================================================================
				// FIM DA LÓGICA PROCEDURAL. AGORA USAMOS O BLOCO PBR PADRÃO.
				// ======================================================================================
                
                InputData inputData;
				ZERO_INITIALIZE(InputData, inputData);
                inputData.positionWS = IN.positionWS;
				inputData.normalWS = IN.normalWS;
				inputData.viewDirectionWS = IN.viewDirWS;
				inputData.shadowCoord = IN.shadowCoord;
                #ifdef LIGHTMAP_ON
                    inputData.bakedGI = SAMPLE_GI(IN.lightmapUV, IN.normalWS);
                #else
                    inputData.bakedGI = SampleSH(IN.normalWS);
                #endif

				SurfaceData surfaceData;
				ZERO_INITIALIZE(SurfaceData, surfaceData);
				surfaceData.albedo = albedo_rgb;
				surfaceData.metallic = metallic;
				surfaceData.smoothness = smoothness;
				surfaceData.occlusion = 1.0h;
				surfaceData.normalTS = IN.normalWS;
				surfaceData.alpha = 1.0h;

				return UniversalFragmentPBR(inputData, surfaceData);
			}
			ENDHLSL
		}

		// Passe de profundidade (DepthOnly)
		Pass
		{
			Name "DepthOnly"
			Tags{"LightMode" = "DepthOnly"}
			ZWrite On
			ColorMask 0

			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"

			struct Attributes {
                float4 positionOS : POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };
			struct Varyings {
                float4 positionCS : SV_POSITION;
                UNITY_VERTEX_INPUT_INSTANCE_ID
            };

			Varyings vert(Attributes input)
			{
				Varyings output;
                UNITY_SETUP_INSTANCE_ID(input);
                UNITY_TRANSFER_INSTANCE_ID(input, output);
				VertexPositionInputs posInputs = GetVertexPositionInputs(input.positionOS.xyz);
				output.positionCS = posInputs.positionCS;
				return output;
			}
			half4 frag(Varyings input) : SV_TARGET {
                UNITY_SETUP_INSTANCE_ID(input);
                return 0;
            }
			ENDHLSL
		}
	}
	FallBack "Universal Render Pipeline/Lit"
}
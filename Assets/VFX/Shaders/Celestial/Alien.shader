/*Shader "Celestial/Surface/AlienURP"
{
    // As propriedades permanecem as mesmas do shader original.
	Properties
	{
		[Header(Flat Terrain)]
		_ShoreCol("Shore Colour", Color) = (0,0,0,1)
		_FlatColA("Flat Colour A", Color) = (0,0,0,1)
		_FlatColB("Flat Colour B", Color) = (0,0,0,1)
		_FlatColBlend("Colour Blend", Range(0,3)) = 1.5
		_FlatColBlendNoise("Blend Noise", Range(0,1)) = 0.3
		_ShoreHeight("Shore Height", Range(0,0.2)) = 0.05
		_ShoreBlend("Shore Blend", Range(0,0.2)) = 0.03
		_MaxFlatHeight("Max Flat Height", Range(0,1)) = 0.5

		[Header(Steep Terrain)]
		_SteepColA("Steep Colour A", Color) = (0,0,0,1)
		_SteepColB("Steep Colour B", Color) = (0,0,0,1)
		_SteepBands("Steep Bands", Range(1, 20)) = 8
		_SteepBandStrength("Band Strength", Range(-1,1)) = 0.5

		[Header(Flat to Steep Transition)]
		_SteepnessThreshold("Steep Threshold", Range(0,1)) = 0.5
		_FlatToSteepBlend("Flat to Steep Blend", Range(0,1)) = 0.1
		_FlatToSteepNoise("Flat to Steep Noise", Range(0,1)) = 0.1


		[Header(Noise)]
		[NoScaleOffset] _NoiseTex ("Noise Texture", 2D) = "white" {}
		_NoiseScale("Noise Scale", Float) = 1

		[Header(Other)]
		_FresnelCol("Fresnel Colour", Color) = (1,1,1,1)
		_FresnelStrengthNear("Fresnel Strength Min", float) = 2
		_FresnelStrengthFar("Fresnel Strength Max", float) = 5
		_FresnelPow("Fresnel Power", float) = 2
		_Smoothness ("Smoothness", Range(0,1)) = 0.5
		_GlossinessFlat ("Smoothness Flat", Range(0,1)) = 0.5
		_Metallic ("Metallic", Range(0,1)) = 0.0

		_TestParams ("Test Params", Vector) = (0,0,0,0)
	}
	SubShader
	{
        // Tags necessárias para a URP identificar o shader corretamente
		Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }
		LOD 200

		Pass
		{
            // Tag de passe da URP para o passe de iluminação principal
			Name "ForwardLit"
			Tags { "LightMode"="UniversalForward" }

			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag

            // Pragmas para garantir que o shader funcione com sombras e luzes adicionais
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS
            #pragma multi_compile_fragment _ _SHADOWS_SOFT

			// Inclusão dos arquivos de biblioteca principais da URP
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
            
            // Seus arquivos de inclusão, renomeados para .hlsl e corrigidos
			#include "../Includes/Triplanar.hlsl" 
			#include "../Includes/Math.hlsl"

            // Definição de todas as propriedades do material para que o HLSL as reconheça
			CBUFFER_START(UnityPerMaterial)
                half4 _ShoreCol, _FlatColA, _FlatColB, _SteepColA, _SteepColB, _FresnelCol;
                half _FlatColBlend, _FlatColBlendNoise, _ShoreHeight, _ShoreBlend, _MaxFlatHeight;
                half _SteepBands, _SteepBandStrength;
                half _SteepnessThreshold, _FlatToSteepBlend, _FlatToSteepNoise;
                half _FresnelStrengthNear, _FresnelStrengthFar, _FresnelPow;
                half _Smoothness, _GlossinessFlat, _Metallic;
                half _NoiseScale;
                float4 _TestParams;
			CBUFFER_END

            // Declaração da textura e seu sampler
            TEXTURE2D(_NoiseTex);
            SAMPLER(sampler_NoiseTex);

            // Variáveis que você precisa definir via C# script
            // Ex: material.SetFloat("bodyScale", 100.0f);
            float bodyScale;
            float2 heightMinMax;
            float oceanLevel;

			struct Attributes
			{
				float4 positionOS   : POSITION;
				float3 normalOS     : NORMAL;
                float4 tangentOS    : TANGENT;
				float4 uv           : TEXCOORD0;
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
			};
			
            // Funções do seu Math.hlsl (pode remover daqui se já estiverem no include)
			//float Blend(float start, float dist, float val) { return smoothstep(start, start + dist, val); }
            float Blend2(float startHeight, float blendDst, float height) { return remap01(height, startHeight, startHeight + blendDst / 2); }

			Varyings vert (Attributes IN)
			{
				Varyings OUT;

                VertexPositionInputs posInputs = GetVertexPositionInputs(IN.positionOS.xyz);

                OUT.positionOS = IN.positionOS.xyz;
                OUT.positionWS = posInputs.positionWS;
                OUT.positionHCS = posInputs.positionCS; // positionHCS é o novo nome para positionCS
                OUT.viewDirWS = GetWorldSpaceViewDir(OUT.positionWS);

                OUT.terrainData = IN.uv;
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);

				float3 bodyWorldCentre = float3(unity_ObjectToWorld[0][3], unity_ObjectToWorld[1][3], unity_ObjectToWorld[2][3]);
                float camRadiiFromSurface = (length(bodyWorldCentre - _WorldSpaceCameraPos.xyz) - bodyScale) / bodyScale;
			    float fresnelT = saturate(camRadiiFromSurface);
                float3 viewDir = normalize(OUT.positionWS - _WorldSpaceCameraPos.xyz);
			    float fresStrength = lerp(_FresnelStrengthNear, _FresnelStrengthFar, fresnelT);

                float fresnelDot = dot(viewDir, normalize(OUT.normalWS));
                OUT.fresnel = saturate(fresStrength * pow(max(0.0, 1.0 + fresnelDot), _FresnelPow));
			    //OUT.fresnel = saturate(fresStrength * pow(1 + dot(viewDir, normalize(OUT.normalWS)), _FresnelPow));

                OUT.shadowCoord = GetShadowCoord(posInputs);
				return OUT;
			}

			half4 frag (Varyings IN) : SV_Target
			{
                IN.normalWS = normalize(IN.normalWS);
                IN.viewDirWS = normalize(IN.viewDirWS);

                // --- Lógica de Geração Procedural (da antiga função 'surf') ---
                float3 sphereNormal = normalize(IN.positionOS);
                float steepness = 1.0 - dot(sphereNormal, IN.normalWS);
                steepness = remap01(steepness, 0, 0.65);
                
                float terrainHeight = length(IN.positionOS);
                float shoreHeight = lerp(heightMinMax.x, 1, oceanLevel);
                float aboveShoreHeight01 = remap01(terrainHeight, shoreHeight, heightMinMax.y);
                float flatHeight01 = remap01(aboveShoreHeight01, 0, _MaxFlatHeight);

                // IMPORTANTE: Sua função triplanar precisa ser adaptada para URP
                // Linha no Alien_URP.shader (versão CORRIGIDA)
                half4 texNoise = triplanar(IN.positionWS, IN.normalWS, _NoiseScale, _NoiseTex, sampler_NoiseTex);
               // half4 texNoise = triplanar(IN.positionWS, IN.normalWS, _NoiseScale, _NoiseTex, sampler_NoiseTex);

                float biomeWeight = saturate(Blend(0, 0.5, IN.terrainData.x + IN.terrainData.y * -0.15));
                float channelBlend = Blend(0, 1, IN.terrainData.w);
                float flatBlendA = lerp(texNoise.r, texNoise.b, channelBlend);
                float spotBlend = lerp(-0.7, 0.7, Blend(0, 2, IN.terrainData.w));

                half3 flatColA = lerp(_FlatColA.rgb, _FlatColB.rgb, saturate(flatHeight01 + (flatBlendA - 0.5) * spotBlend));
                half3 flatColB = lerp(_FlatColB.rgb, _FlatColA.rgb, saturate(flatHeight01 + (flatBlendA - 0.5) * spotBlend));
                half3 flatTerrainCol = lerp(flatColA, flatColB, biomeWeight);
                
                float shoreBlendWeight = 1 - Blend(_ShoreHeight, _ShoreBlend, flatHeight01);
                flatTerrainCol = lerp(flatTerrainCol, _ShoreCol.rgb, shoreBlendWeight);

                float3 sphereTangent = normalize(float3(-sphereNormal.z, 0, sphereNormal.x));
                float3 normalTangent = normalize(IN.normalWS - sphereNormal * dot(IN.normalWS, sphereNormal));
                float banding = dot(sphereTangent, normalTangent) * 0.5 + 0.5;
                banding += (texNoise.a - 0.5) * 0.1;
                banding = (int)(banding * (_SteepBands + 1)) / _SteepBands;
                banding = (abs(banding - 0.5) * 2 - 0.5) * _SteepBandStrength;
                half3 steepTerrainCol = lerp(_SteepColA.rgb, _SteepColB.rgb, aboveShoreHeight01 + banding);


                float flatBlendNoise = (texNoise.b - 0.5) * -_FlatToSteepNoise;
                float flatStrength = 1 - Blend2(_SteepnessThreshold + flatBlendNoise, saturate(_FlatToSteepBlend), steepness);
                
                // 1. Renomeamos a variável para maior clareza
                half3 albedo_rgb = lerp(steepTerrainCol, flatTerrainCol, flatStrength);
                albedo_rgb = lerp(albedo_rgb, _FresnelCol.rgb, IN.fresnel);
                
                half smoothness = max(steepness * _Smoothness, _GlossinessFlat);
                half metallic = _Metallic;
                
                InputData inputData;
                inputData.positionWS = IN.positionWS;
                inputData.normalWS = IN.normalWS;
                inputData.viewDirectionWS = IN.viewDirWS;
                inputData.shadowCoord = IN.shadowCoord;
                
                SurfaceData surfaceData;
                ZERO_INITIALIZE(SurfaceData, surfaceData);
                // 2. Passamos a cor RGB para o campo .albedo
                surfaceData.albedo = albedo_rgb;
                surfaceData.metallic = metallic;
                surfaceData.specular = half3(0.5, 0.5, 0.5);
                surfaceData.smoothness = smoothness;
                surfaceData.occlusion = 1.0h;
                surfaceData.normalTS = IN.normalWS;
                // 3. Adicionamos a informação de alpha explicitamente
                surfaceData.alpha = 1.0h; 
                
                // 4. A função PBR já retorna um half4, então podemos retorná-la diretamente
                return UniversalFragmentPBR(inputData, surfaceData);
			}
			ENDHLSL
		}

        // Passe de "DepthOnly" para garantir que o objeto renderize sombras corretamente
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

            struct Attributes { float4 positionOS : POSITION; };
            struct Varyings { float4 positionCS : SV_POSITION; };

            Varyings vert(Attributes input)
            {
                Varyings output;
                output.positionCS = TransformObjectToHClip(input.positionOS.xyz);
                return output;
            }

            half4 frag(Varyings input) : SV_TARGET
            {
                return 0;
            }
            ENDHLSL
        }
	}
	FallBack "Universal Render Pipeline/Lit"
}*/


// VERSÃO FINAL v6 - COM SUPORTE A GLOBAL ILLUMINATION
Shader "Celestial/Alien"
{
	Properties
	{
		[Header(Flat Terrain)]
		_ShoreCol("Shore Colour", Color) = (0,0,0,1)
		_FlatColA("Flat Colour A", Color) = (0,0,0,1)
		_FlatColB("Flat Colour B", Color) = (0,0,0,1)
		_FlatColBlend("Colour Blend", Range(0,3)) = 1.5
		_FlatColBlendNoise("Blend Noise", Range(0,1)) = 0.3
		_ShoreHeight("Shore Height", Range(0,0.2)) = 0.05
		_ShoreBlend("Shore Blend", Range(0,0.2)) = 0.03
		_MaxFlatHeight("Max Flat Height", Range(0,1)) = 0.5

		[Header(Steep Terrain)]
		_SteepColA("Steep Colour A", Color) = (0,0,0,1)
		_SteepColB("Steep Colour B", Color) = (0,0,0,1)
		_SteepBands("Steep Bands", Range(1, 20)) = 8
		_SteepBandStrength("Band Strength", Range(-1,1)) = 0.5

		[Header(Flat to Steep Transition)]
		_SteepnessThreshold("Steep Threshold", Range(0,1)) = 0.5
		_FlatToSteepBlend("Flat to Steep Blend", Range(0,1)) = 0.1
		_FlatToSteepNoise("Flat to Steep Noise", Range(0,1)) = 0.1

		[Header(Noise)]
		[NoScaleOffset] _NoiseTex ("Noise Texture", 2D) = "white" {}
		_NoiseScale("Noise Scale", Float) = 1

		[Header(Other)]
		_FresnelCol("Fresnel Colour", Color) = (1,1,1,1)
		_FresnelStrengthNear("Fresnel Strength Min", float) = 2
		_FresnelStrengthFar("Fresnel Strength Max", float) = 5
		_FresnelPow("Fresnel Power", float) = 2
		_Smoothness ("Smoothness", Range(0,1)) = 0.5
		_GlossinessFlat ("Smoothness Flat", Range(0,1)) = 0.5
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
            // Adicionamos pragmas para Lightmaps e GI
            #pragma multi_compile_instancing
            #pragma multi_compile _ LIGHTMAP_ON

			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"
			#include "../Includes/Triplanar.hlsl"
			#include "../Includes/Math.hlsl"

			CBUFFER_START(UnityPerMaterial)
				half4 _ShoreCol, _FlatColA, _FlatColB, _SteepColA, _SteepColB, _FresnelCol;
				half _FlatColBlend, _FlatColBlendNoise, _ShoreHeight, _ShoreBlend, _MaxFlatHeight;
				half _SteepBands, _SteepBandStrength;
				half _SteepnessThreshold, _FlatToSteepBlend, _FlatToSteepNoise;
				half _FresnelStrengthNear, _FresnelStrengthFar, _FresnelPow;
				half _Smoothness, _GlossinessFlat, _Metallic;
				half _NoiseScale;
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
				float4 uv           : TEXCOORD0; // UV da textura principal
                // MUDANÇA 1: Adicionamos o canal de UV do lightmap
                float2 uv1          : TEXCOORD1; // UV do Lightmap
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
                // MUDANÇA 2: Adicionamos um campo para passar o UV do lightmap
                float2 lightmapUV   : TEXCOORD7;
                UNITY_VERTEX_INPUT_INSTANCE_ID
			};

			float Blend2(float startHeight, float blendDst, float height)
			{
				return remap01(height, startHeight, startHeight + blendDst / 2.0);
			}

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

                // MUDANÇA 3: Copiamos as coordenadas de UV do lightmap, aplicando a escala/offset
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

				// ... (Lógica procedural do seu shader, sem alterações)
				float3 sphereNormal = normalize(IN.positionOS);
				float steepness = 1.0 - dot(sphereNormal, IN.normalWS);
				steepness = remap01(steepness, 0, 0.65);
				float terrainHeight = length(IN.positionOS);
				float shoreHeight = lerp(heightMinMax.x, 1, oceanLevel);
				float aboveShoreHeight01 = remap01(terrainHeight, shoreHeight, heightMinMax.y);
				float flatHeight01 = remap01(aboveShoreHeight01, 0, _MaxFlatHeight);
				half4 texNoise = triplanar(IN.positionWS, IN.normalWS, _NoiseScale, _NoiseTex, sampler_NoiseTex);
				float biomeWeight = saturate(Blend(0, 0.5, IN.terrainData.x + IN.terrainData.y * -0.15));
				float channelBlend = Blend(0, 1, IN.terrainData.w);
				float flatBlendA = lerp(texNoise.r, texNoise.b, channelBlend);
				float spotBlend = lerp(-0.7, 0.7, Blend(0, 2, IN.terrainData.w));
				half3 flatColA = lerp(_FlatColA.rgb, _FlatColB.rgb, saturate(flatHeight01 + (flatBlendA - 0.5) * spotBlend));
				half3 flatColB = lerp(_FlatColB.rgb, _FlatColA.rgb, saturate(flatHeight01 + (flatBlendA - 0.5) * spotBlend));
				half3 flatTerrainCol = lerp(flatColA, flatColB, biomeWeight);
				float shoreBlendWeight = 1 - Blend(_ShoreHeight, _ShoreBlend, flatHeight01);
				flatTerrainCol = lerp(flatTerrainCol, _ShoreCol.rgb, shoreBlendWeight);
				float3 sphereTangent = normalize(float3(-sphereNormal.z, 0, sphereNormal.x));
				float3 normalTangent = normalize(IN.normalWS - sphereNormal * dot(IN.normalWS, sphereNormal));
				float banding = dot(sphereTangent, normalTangent) * 0.5 + 0.5;
				banding += (texNoise.a - 0.5) * 0.1;
				banding = (int)(banding * (_SteepBands + 1)) / _SteepBands;
				banding = (abs(banding - 0.5) * 2 - 0.5) * _SteepBandStrength;
				half3 steepTerrainCol = lerp(_SteepColA.rgb, _SteepColB.rgb, aboveShoreHeight01 + banding);
				float flatBlendNoise = (texNoise.b - 0.5) * -_FlatToSteepNoise;
				float flatStrength = 1 - Blend2(_SteepnessThreshold + flatBlendNoise, saturate(_FlatToSteepBlend), steepness);
				half3 albedo_rgb = lerp(steepTerrainCol, flatTerrainCol, flatStrength);
				albedo_rgb = lerp(albedo_rgb, _FresnelCol.rgb, IN.fresnel);
				half smoothness = max(steepness * _Smoothness, _GlossinessFlat);
				half metallic = _Metallic;
                // ... (Fim da lógica procedural)


                // MUDANÇA 4: Calculamos o Baked GI e o colocamos no InputData
                InputData inputData;
				ZERO_INITIALIZE(InputData, inputData); // Zeramos o InputData para segurança
                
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
			struct Attributes { float4 positionOS : POSITION; };
			struct Varyings { float4 positionCS : SV_POSITION; };
			Varyings vert(Attributes input)
			{
				Varyings output;
				VertexPositionInputs posInputs = GetVertexPositionInputs(input.positionOS.xyz);
				output.positionCS = posInputs.positionCS;
				return output;
			}
			half4 frag(Varyings input) : SV_TARGET { return 0; }
			ENDHLSL
		}
	}
	FallBack "Universal Render Pipeline/Lit"
}
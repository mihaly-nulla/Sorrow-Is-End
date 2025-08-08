// Shader "OceanMask" convertido para Universal Render Pipeline
Shader "Hidden/OceanMask"
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {} // Não é usado, mas é bom ter para compatibilidade
	}
	SubShader
	{
        // As tags do pipeline são importantes
		Tags { "RenderPipeline"="UniversalPipeline" }
        
        // Estas configurações são cruciais para um efeito de tela cheia e permanecem as mesmas
		Cull Off ZWrite Off ZTest Always

		Pass
		{
			HLSLPROGRAM
			#pragma vertex vert
			#pragma fragment frag

			#include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
			#include "../Includes/Math.hlsl" // Usando nossa versão já convertida do Math.hlsl

			struct Attributes
			{
				float4 positionOS : POSITION;
				float2 uv         : TEXCOORD0;
			};

			struct Varyings
			{
				float4 positionHCS : SV_POSITION;
				float2 uv          : TEXCOORD0;
				float3 viewVector  : TEXCOORD1;
			};

			Varyings vert (Attributes IN)
			{
				Varyings OUT;
                // Equivalente URP para a transformação de vértice
				OUT.positionHCS = TransformObjectToHClip(IN.positionOS.xyz);
				OUT.uv = IN.uv;
                
                // A lógica para calcular o vetor de visão no mundo é a mesma,
                // pois as matrizes unity_CameraInvProjection e unity_CameraToWorld ainda existem na URP.
				float3 viewVector = mul(unity_CameraInvProjection, float4(IN.uv.xy * 2 - 1, 0, -1)).xyz;
				OUT.viewVector = mul(unity_CameraToWorld, float4(viewVector,0)).xyz;
				return OUT;
			}

            // Colocamos as variáveis uniformes dentro de um CBUFFER
            CBUFFER_START(UnityPerMaterial)
            CBUFFER_END

			CBUFFER_START(_CustomProperties)
				static const int maxNumSpheres = 10;
				float4 spheres[maxNumSpheres];
				int numSpheres;
			CBUFFER_END

			half4 frag (Varyings IN) : SV_Target
			{
                // A lógica do fragment shader é 100% idêntica, pois é matemática pura.
				float3 rayOrigin = _WorldSpaceCameraPos;
				float3 rayDir = normalize(IN.viewVector);

				for (int sphereIndex = 0; sphereIndex < numSpheres; sphereIndex++) {
                    // raySphere vem do nosso Math.hlsl
					float2 hitInfo = raySphere(spheres[sphereIndex].xyz, spheres[sphereIndex].w, rayOrigin, rayDir);
					if (hitInfo.y > 0) {
						return half4(1, 1, 1, 1); // Retorna branco sólido
					}
				}
				return half4(0, 0, 0, 0); // Retorna preto sólido (e transparente)
			}
			ENDHLSL
		}
	}
}
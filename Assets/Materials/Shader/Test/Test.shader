// Shader de Superfície de Água para URP
Shader "Celestial/Ocean Surface URP"
{
    Properties
    {
        [Header(Water Color)]
        _ShallowColor("Shallow Color", Color) = (0.5, 0.8, 0.9, 1.0)
        _DeepColor("Deep Color", Color) = (0.1, 0.2, 0.6, 1.0)
        _DepthMaxDistance("Depth Max Distance", Float) = 20
        
        [Header(Waves)]
        _WaveNormalA ("Wave Normal A (RG)", 2D) = "bump" {}
        _WaveSpeedA ("Wave Speed A (XY)", Vector) = (0.02, 0.01, 0, 0)
        _WaveNormalB ("Wave Normal B (RG)", 2D) = "bump" {}
        _WaveSpeedB ("Wave Speed B (XY)", Vector) = (-0.01, 0.03, 0, 0)
        _WaveStrength("Wave Strength", Range(0, 1)) = 0.2

        [Header(Surface Properties)]
        _Smoothness("Smoothness", Range(0, 1)) = 0.9
        _Metallic("Metallic", Range(0, 1)) = 0.1
    }

    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" "RenderPipeline"="UniversalPipeline" }

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode"="UniversalForward" }
            
            // Configurações para transparência
            Blend SrcAlpha OneMinusSrcAlpha
            ZWrite Off

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _ADDITIONAL_LIGHTS_VERTEX _ADDITIONAL_LIGHTS

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS   : POSITION;
                float3 normalOS     : NORMAL;
                float4 tangentOS    : TANGENT;
                float2 uv           : TEXCOORD0;
            };

            struct Varyings
            {
                float4 positionHCS  : SV_POSITION;
                float3 positionWS   : TEXCOORD0;
                float3 normalWS     : TEXCOORD1;
                float4 screenPos    : TEXCOORD2;
                float2 waveUV1      : TEXCOORD3;
                float2 waveUV2      : TEXCOORD4;
                float3 viewDirWS    : TEXCOORD5;
            };
            
            CBUFFER_START(UnityPerMaterial)
                half4 _ShallowColor;
                half4 _DeepColor;
                float _DepthMaxDistance;
                float4 _WaveSpeedA;
                float4 _WaveSpeedB;
                half _WaveStrength;
                half _Smoothness;
                half _Metallic;
            CBUFFER_END

            TEXTURE2D(_WaveNormalA); SAMPLER(sampler_WaveNormalA);
            TEXTURE2D(_WaveNormalB); SAMPLER(sampler_WaveNormalB);
            TEXTURE2D_X(_CameraDepthTexture); SAMPLER(sampler_CameraDepthTexture);

            Varyings vert(Attributes IN)
            {
                Varyings OUT;
                ZERO_INITIALIZE(Varyings, OUT);

                VertexPositionInputs posInputs = GetVertexPositionInputs(IN.positionOS.xyz);
                OUT.positionHCS = posInputs.positionCS;
                OUT.positionWS = posInputs.positionWS;
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
                OUT.screenPos = ComputeScreenPos(OUT.positionHCS);
                OUT.viewDirWS = GetWorldSpaceViewDir(OUT.positionWS);

                // Calcula as coordenadas de UV para as ondas animadas
                OUT.waveUV1 = IN.uv * 2.0 + _Time.y * _WaveSpeedA.xy;
                OUT.waveUV2 = IN.uv * 2.0 + _Time.y * _WaveSpeedB.xy;

                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                // --- Cálculo da Profundidade ---
                // Pegamos a posição do pixel na tela (de 0 a 1)
                float2 screenUV = IN.screenPos.xy / IN.screenPos.w;
                // Lemos a profundidade do terreno que está no Depth Buffer
                float depth = LOAD_TEXTURE2D_X(_CameraDepthTexture, uint2(screenUV * _ScreenParams.xy)).r;
                // Reconstruímos a posição no mundo do pixel do terreno
                float3 terrainPosWS = ComputeWorldSpacePosition(screenUV, depth, UNITY_MATRIX_I_VP);
                // A profundidade da água é a distância vertical entre a superfície e o fundo.
                float waterDepth = IN.positionWS.y - terrainPosWS.y;
                // Criamos um fator de 0 a 1 baseado na profundidade.
                half depthFactor = saturate(waterDepth / _DepthMaxDistance);

                // --- Cálculo da Cor ---
                // Misturamos as cores de água rasa e funda usando o fator de profundidade.
                half4 waterColor = lerp(_ShallowColor, _DeepColor, depthFactor);

                // --- Cálculo das Ondas (Normal Mapping) ---
                // Sampleamos as duas texturas de normais com UVs animados
                half3 normalA = UnpackNormal(SAMPLE_TEXTURE2D(_WaveNormalA, sampler_WaveNormalA, IN.waveUV1));
                half3 normalB = UnpackNormal(SAMPLE_TEXTURE2D(_WaveNormalB, sampler_WaveNormalB, IN.waveUV2));
                // Misturamos as normais das ondas com a normal da esfera
                half3 finalNormal = normalize(lerp(IN.normalWS, normalize(normalA + normalB), _WaveStrength));

                // --- Preparação para Iluminação PBR ---
                half3 albedo = waterColor.rgb;
                half alpha = waterColor.a;
                half metallic = _Metallic;
                half smoothness = _Smoothness;

                InputData inputData;
                ZERO_INITIALIZE(InputData, inputData);
                inputData.positionWS = IN.positionWS;
                inputData.normalWS = finalNormal; // Usamos a normal com ondas para a iluminação
                inputData.viewDirectionWS = IN.viewDirWS;
                // Para simplificar, omitimos sombras e GI neste shader básico.
                Light mainLight = GetMainLight();
                inputData.shadowCoord = float4(0,0,0,0);
                inputData.bakedGI = SampleSH(finalNormal);
                
                SurfaceData surfaceData;
                ZERO_INITIALIZE(SurfaceData, surfaceData);
                surfaceData.albedo = albedo;
                surfaceData.metallic = metallic;
                surfaceData.smoothness = smoothness;
                surfaceData.occlusion = 1.0h;
                surfaceData.normalTS = finalNormal;
                surfaceData.alpha = alpha;

                return UniversalFragmentPBR(inputData, surfaceData);
            }
            ENDHLSL
        }
        
        // Adicionamos o passe de profundidade para que o oceano também escreva no depth buffer (importante para efeitos de câmera)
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
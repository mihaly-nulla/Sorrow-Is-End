Shader "Space Graphics Toolkit/SgtAuroraVolume"
{
	Properties
	{
		_SGT_Color ("Base Color", Color) = (0.15, 1.0, 0.45, 1.0)
		_SGT_Brightness ("Brightness", Float) = 2.5

		[Space]

		_SGT_LowerColor ("Lower Fringe Color", Color) = (0.85, 0.15, 0.55, 1.0)
		_SGT_LowerTint ("Lower Fringe Strength", Range(0.0, 1.0)) = 0.65
		_SGT_LowerHeight ("Lower Fringe Height", Range(0.05, 0.5)) = 0.22
		_SGT_UpperColor ("Upper Ray Color", Color) = (0.95, 0.12, 0.18, 1.0)
		_SGT_UpperTint ("Upper Ray Strength", Range(0.0, 1.0)) = 0.75
		_SGT_UpperHeight ("Upper Ray Start", Range(0.25, 0.9)) = 0.45

		[Space]

		_SGT_OcclusionStrength ("Planet Occlusion Density", Range(0.0, 15.0)) = 4.5
		_SGT_OcclusionSoftness ("Limb Haze Softness", Range(0.01, 0.35)) = 0.08

		[Space]

		_SGT_NorthCoverage ("North Pole Coverage", Range(0.0, 1.0)) = 0.42
		_SGT_SouthCoverage ("South Pole Coverage", Range(0.0, 1.0)) = 0.42
		_SGT_RingThickness ("Oval Ring Thickness", Range(0.02, 0.45)) = 0.14

		[Space]

		_SGT_RibbonScale ("Ribbon Wave Scale", Float) = 3.2
		_SGT_RibbonWarp ("Ribbon Turbulence", Range(0.0, 2.5)) = 0.85
		_SGT_RayFrequency ("Vertical Curtain Rays", Float) = 26.0
		_SGT_RaySharpness ("Ray Contrast", Range(0.0, 1.0)) = 0.65
		_SGT_DetailStrength ("Close-Up Detail Strength", Range(0.0, 1.0)) = 1.0
	}

	CGINCLUDE

	#include "../../../Volumetrics/Required/Shaders/SgtVolumeShader.cginc"

	CBUFFER_START(UnityPerMaterial)
		float4 _SGT_Color;
		float  _SGT_Brightness;

		float4 _SGT_LowerColor;
		float  _SGT_LowerTint;
		float  _SGT_LowerHeight;
		float4 _SGT_UpperColor;
		float  _SGT_UpperTint;
		float  _SGT_UpperHeight;

		float  _SGT_PlanetRadius;
		float  _SGT_AuroraHeight;

		float  _SGT_OcclusionStrength;
		float  _SGT_OcclusionSoftness;

		float  _SGT_NorthCoverage;
		float  _SGT_SouthCoverage;
		float  _SGT_RingThickness;

		float  _SGT_RibbonScale;
		float  _SGT_RibbonWarp;
		float  _SGT_RayFrequency;
		float  _SGT_RaySharpness;
		float  _SGT_DetailStrength;
	CBUFFER_END

	float hash13(float3 p)
	{
		p = frac(p * 0.1031);
		p += dot(p, p.yzx + 33.33);
		return frac((p.x + p.y) * p.z);
	}

	float noise3(float3 x)
	{
		float3 i = floor(x);
		float3 f = frac(x);
		f = f * f * (3.0 - 2.0 * f);
		float n000 = hash13(i + float3(0.0, 0.0, 0.0));
		float n100 = hash13(i + float3(1.0, 0.0, 0.0));
		float n010 = hash13(i + float3(0.0, 1.0, 0.0));
		float n110 = hash13(i + float3(1.0, 1.0, 0.0));
		float n001 = hash13(i + float3(0.0, 0.0, 1.0));
		float n101 = hash13(i + float3(1.0, 0.0, 1.0));
		float n011 = hash13(i + float3(0.0, 1.0, 1.0));
		float n111 = hash13(i + float3(1.0, 1.0, 1.0));
		return lerp(lerp(lerp(n000, n100, f.x), lerp(n010, n110, f.x), f.y),
		            lerp(lerp(n001, n101, f.x), lerp(n011, n111, f.x), f.y), f.z);
	}

	float3 EvaluateAuroraAltitudeColor(float3 baseColor, float hNorm)
	{
		float h = saturate(hNorm);

		float lowerWeight = (1.0 - smoothstep(0.0, _SGT_LowerHeight, h)) * _SGT_LowerTint;
		float upperWeight = smoothstep(_SGT_UpperHeight, 1.0, h) * _SGT_UpperTint;

		float3 color = baseColor;
		color = lerp(color, _SGT_LowerColor.rgb, lowerWeight);
		color = lerp(color, _SGT_UpperColor.rgb, upperWeight);

		return color;
	}

	// Computes smooth planetary occlusion factor [0..1] for sample point q
	// Only occludes lines of sight that actually intersect PlanetRadius
	float ComputePlanetOcclusion(float3 rayOrigin, float3 rayDir, float tSample, float planetR)
	{
		if (_SGT_OcclusionStrength <= 0.0001 || planetR <= 0.0001) return 1.0;

		float tClosest = -dot(rayOrigin, rayDir);

		// Sample is in front of the planet's center plane relative to camera
		if (tSample <= tClosest) return 1.0;

		float3 closestPt = rayOrigin + rayDir * tClosest;
		float b = length(closestPt);

		// Ray misses the PlanetRadius sphere completely -> no fading
		if (b >= planetR) return 1.0;

		// Half-chord length through the PlanetRadius sphere
		float halfChord = sqrt(max(0.0, planetR * planetR - b * b));
		float tEnter = max(0.0, tClosest - halfChord);
		float tExit  = min(tSample, tClosest + halfChord);

		float pathInPlanet = max(0.0, tExit - tEnter);

		// Feather softly inward from the PlanetRadius limb edge
		float innerEdge    = max(0.0, planetR - _SGT_OcclusionSoftness);
		float limbWeight   = smoothstep(planetR, innerEdge, b);
		float opticalDepth = (pathInPlanet / planetR) * limbWeight * _SGT_OcclusionStrength;

		return exp(-opticalDepth * 2.5);
	}

	ENDCG

	SubShader
	{
		Tags { "Queue"="Transparent" "RenderType"="Transparent" "DisableBatching"="True" }

		Pass // Ray march
		{
			ZWrite Off ZTest Always Cull Back
			CGPROGRAM
			#pragma vertex Vert
			#pragma fragment Frag
			#define _SGT_CUTOFF 0.002

			void Frag (v2f i, out f2g o)
			{
				float2 jitteredUV = i.uv + _SGT_CheckerboardOffset.xy;
				float3 worldFarPt = SGT_GetQuadWorldFarPoint(jitteredUV);
				float3 localFarPt = mul(_SGT_WorldToLocal, float4(worldFarPt, 1.0)).xyz;
				float3 rayOrigin  = mul(_SGT_WorldToLocal, float4(_SGT_CameraPos, 1.0)).xyz;
				float3 rayDir     = normalize(localFarPt - rayOrigin);

				if (dot(rayDir, localFarPt) <= 0.0) { o.color = 0; o.depth = 0; return; }

				// Aurora starts at the outer Radius (1.0) and thickness pulls the bottom edge inward toward PlanetRadius
				float rOuter = 1.0;
				float rInner = max(_SGT_PlanetRadius, rOuter - _SGT_AuroraHeight);

				if (rOuter <= rInner) { o.color = 0; o.depth = 0; return; }

				// Ray-sphere intersection against outer aurora shell
				float bOuter = dot(rayOrigin, rayDir);
				float cOuter = dot(rayOrigin, rayOrigin) - rOuter * rOuter;
				float hOuter = bOuter * bOuter - cOuter;

				if (hOuter <= 0.0) { o.color = 0; o.depth = 0; return; }

				float sqrtHOuter = sqrt(hOuter);
				float tStart     = max(0.0, -bOuter - sqrtHOuter);
				float tEnd       = -bOuter + sqrtHOuter;

				if (tEnd <= tStart) { o.color = 0; o.depth = 0; return; }

				float cInner = dot(rayOrigin, rayOrigin) - rInner * rInner;
				float hInner = bOuter * bOuter - cInner;

				float seg0Start = tStart;
				float seg0End   = tEnd;
				float seg1Start = 0.0;
				float seg1End   = 0.0;

				if (hInner > 0.0)
				{
					float sqrtHInner  = sqrt(hInner);
					float tInnerEnter = -bOuter - sqrtHInner;
					float tInnerExit  = -bOuter + sqrtHInner;

					if (tInnerEnter > tStart && tInnerExit < tEnd)
					{
						seg0End   = tInnerEnter;
						seg1Start = tInnerExit;
						seg1End   = tEnd;
					}
					else if (tInnerEnter <= tStart && tInnerExit > tStart)
					{
						seg0Start = tInnerExit;
					}
				}

				if (_SGT_OcclusionStrength > 8.0 && seg1End > seg1Start)
				{
					float rCore = max(0.01, _SGT_PlanetRadius - _SGT_OcclusionSoftness);
					float cCore = dot(rayOrigin, rayOrigin) - rCore * rCore;
					float hCore = bOuter * bOuter - cCore;
					if (hCore > 0.0 && (-bOuter - sqrt(hCore)) < seg1Start)
					{
						seg1End = seg1Start;
					}
				}

				float totalActiveDist = (seg0End - seg0Start) + (seg1End - seg1Start);
				if (totalActiveDist <= 0.00001) { o.color = 0; o.depth = 0; return; }

				int   maxSteps       = max(8, (int)round(2.0 / max(_SGT_StepData.x, 0.0001)));
				float stepSize       = totalActiveDist / maxSteps;
				float jitter         = SGT_Jitter(jitteredUV);
				float s              = jitter * stepSize;

				float4 colorTransmission = float4(0, 0, 0, 1.0);
				float2 tSum              = 0;
				float  animTime          = _SGT_AnimationData.z;
				float  shellThickness    = max(rOuter - rInner, 0.00001);
				float  seg0Len           = seg0End - seg0Start;
				float  detailRange       = max(shellThickness * 12.0, 0.02);
				float  camAltDist        = max(0.0, length(rayOrigin) - rOuter);

				for (int j = 0; j < maxSteps && s < totalActiveDist && colorTransmission.a > _SGT_CUTOFF; j++)
				{
					float t = (s < seg0Len) ? (seg0Start + s) : (seg1Start + (s - seg0Len));
					float3 q = rayOrigin + rayDir * t;
					float  r = length(q);

					if (r >= rInner && r <= rOuter)
					{
						float3 dir   = q / max(r, 0.0001);
						float  hNorm = saturate((r - rInner) / shellThickness);

						bool  isNorth  = dir.y >= 0.0;
						float coverage = isNorth ? _SGT_NorthCoverage : _SGT_SouthCoverage;

						if (coverage > 0.001)
						{
							float targetSinLat = lerp(0.985, 0.05, coverage);
							float absSinLat    = abs(dir.y);

							float3 warpCoord    = dir * _SGT_RibbonScale + float3(animTime * 0.25, animTime * 0.12, -animTime * 0.22);
							float  nWarp1       = noise3(warpCoord);
							float  nWarp2       = noise3(warpCoord * 2.15 - float3(0.0, animTime * 0.35, 0.0));
							float  ribbonOffset = ((nWarp1 * 0.65 + nWarp2 * 0.35) - 0.5) * _SGT_RibbonWarp * 0.25;

							float lon          = atan2(dir.z, dir.x);
							float magneticTilt = sin(lon + (isNorth ? 0.4 : -0.6)) * 0.045 * coverage;

							float signedDist   = (absSinLat + ribbonOffset + magneticTilt) - targetSinLat;
							float distFromOval = abs(signedDist);
							float ringHalfW    = max(_SGT_RingThickness * 0.5, 0.005);

							if (distFromOval < ringHalfW * 2.5)
							{
								float closeFactor   = (1.0 - smoothstep(detailRange * 0.5, detailRange * 2.5, camAltDist)) * _SGT_DetailStrength;
								float baseRibbon    = exp(-pow(distFromOval / ringHalfW, 2.0) * 1.6);
								float foldCoord     = (signedDist / ringHalfW) * 3.0;
								float subRibbons    = 0.525 + 0.95 * pow(0.5 + 0.5 * cos(foldCoord * 6.283185), 2.0);
								float ribbonProfile = baseRibbon * lerp(1.0, subRibbons, closeFactor);

								float bottomEdge = lerp(0.14, 0.04, closeFactor);
								float bottomFade = smoothstep(0.0, bottomEdge, hNorm);
								float topFade    = pow(saturate(1.0 - hNorm), 1.45);
								float altProfile = bottomFade * topFade;

								float rayPhase     = lon * _SGT_RayFrequency + nWarp1 * 6.5 + animTime * 1.4;
								float fineRays     = 0.5 + 0.5 * sin(rayPhase);
								float secondary    = 0.5 + 0.5 * sin(lon * (_SGT_RayFrequency * 2.3) - nWarp2 * 8.0 - animTime * 2.1);
								float baseRays     = pow(fineRays * 0.7 + secondary * 0.3, 1.5);
								float microPhase   = lon * (_SGT_RayFrequency * 5.8) + (nWarp1 - nWarp2) * 10.0 + hNorm * 1.2 + animTime * 2.8;
								float microRays    = 0.64 + 1.15 * pow(0.5 + 0.5 * sin(microPhase), 3.0);
								float combinedRays = baseRays * lerp(1.0, microRays, closeFactor);
								float rayPattern   = lerp(1.0, combinedRays, _SGT_RaySharpness);

								float arcMask = smoothstep(0.22, 0.78, nWarp2);

								float dens = ribbonProfile * altProfile * rayPattern * (0.35 + 0.65 * arcMask);

								if (dens > 0.001)
								{
									float occlusion = ComputePlanetOcclusion(rayOrigin, rayDir, t, _SGT_PlanetRadius);
									dens *= occlusion;

									if (dens > 0.0005)
									{
										float3 altitudeColor = EvaluateAuroraAltitudeColor(_SGT_Color.rgb, hNorm);
										float  lowerBoost    = 1.0 + (1.0 - hNorm) * 0.25;

										float  alpha  = 1.0 - exp(-dens * (stepSize / shellThickness) * 0.65);
										float3 emis   = altitudeColor * _SGT_Brightness * lowerBoost;
										float  weight = alpha * colorTransmission.a;

										colorTransmission.rgb += emis * weight;
										tSum += float2(t * weight, weight);
										colorTransmission.a *= (1.0 - alpha);
									}
								}
							}
						}
					}

					s += stepSize;
				}

				float avgDist   = tSum.y > 0.0001 ? (tSum.x / tSum.y) : tEnd;
				float finalDist = lerp(tEnd, avgDist, saturate(tSum.y * 100.0));
				float worldDist = distance(_SGT_CameraPos, mul(_SGT_LocalToWorld, float4(rayOrigin + rayDir * finalDist, 1.0)).xyz);

				o.color = float4(colorTransmission.rgb, 1.0 - colorTransmission.a);
				o.depth = worldDist;
			}
			ENDCG
		}

		Pass // TAA Pass
		{
			ZWrite Off ZTest Always Cull Back
			CGPROGRAM
			#pragma vertex Vert
			#pragma fragment Frag

			void Frag(v2f i, out f2g o)
			{
				SGT_ApplyTAA(i.uv, o.color, o.depth.r);
				o.depth.gba = 0;
			}
			ENDCG
		}
	}
}
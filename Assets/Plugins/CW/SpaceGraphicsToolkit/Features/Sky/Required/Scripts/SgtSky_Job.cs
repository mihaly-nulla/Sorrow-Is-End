using System.Collections;
using System.Collections.Generic;
using UnityEngine;
using Unity.Jobs;
using UnityEngine.Jobs;
using Unity.Mathematics;
using Unity.Burst;
using Unity.Collections;

namespace SpaceGraphicsToolkit.Sky
{
	public partial class SgtSky
	{
	
		[BurstCompile]
		private struct RadianceJob : IJobParallelFor
		{
			[ReadOnly] public int3   Size;
			[ReadOnly] public double  PlanetRadius;
			[ReadOnly] public double  AtmosphereHeight;
			[ReadOnly] public double  Density;

			[ReadOnly] public ParticleData Rayleigh; // (0.175, 0.409, 1.000) * 33.10,  8.0km, 0.0,  0km
			[ReadOnly] public ParticleData Mie;      // (1.000, 1.000, 1.000) * 3.996,  1.2km, 4.4,  0km
			[ReadOnly] public ParticleData Ozone;    // (0.345, 1.000, 0.045) * 1.881, 25.0km, 0.0, 15km

			[WriteOnly] public NativeArray<float4> Pixels;

			[ReadOnly] public int2                LutSize;
			[ReadOnly] public NativeArray<float4> LutPixels;

			public static float4 Sample_Clamp(NativeArray<float4> data, int2 size, long x, long y)
			{
				x = math.clamp(x, 0, size.x - 1);
				y = math.clamp(y, 0, size.y - 1);

				return data[(int)x + (int)y * size.x];
			}

			public static float4 Sample_Linear_Clamp(NativeArray<float4> data, int2 size, double2 pixel)
			{
				var fracX = (float)((pixel.x % 1.0 + 1.0) % 1.0);
				var fracY = (float)((pixel.y % 1.0 + 1.0) % 1.0);
				var x     = (long)math.floor(pixel.x % size.x);
				var y     = (long)math.floor(pixel.y % size.y);

				var bl0 = Sample_Clamp(data, size, x    , y    );
				var br0 = Sample_Clamp(data, size, x + 1, y    );
				var tl0 = Sample_Clamp(data, size, x    , y + 1);
				var tr0 = Sample_Clamp(data, size, x + 1, y + 1);

				var b0 = math.lerp(bl0, br0, fracX);
				var t0 = math.lerp(tl0, tr0, fracX);

				return math.lerp(b0, t0, fracY);
			}

			private double3 SGT_GetScattering(double3 pos, out double3 rayScattering, out double3 mieScattering)
			{
				var altitude     = math.max(0.0f, math.length(pos) - PlanetRadius);
				var rawR         = math.exp(-altitude / Rayleigh.Height);
				var topR         = math.exp(-AtmosphereHeight / Rayleigh.Height);
				var rayDensity   = (rawR - topR) / (1.0 - topR);
				var rawM         = math.exp(-altitude / Mie.Height);
				var topM         = math.exp(-AtmosphereHeight / Mie.Height);
				var mieDensity   = (rawM - topM) / (1.0 - topM);
				var ozoneDensity = math.max(0.0, 1.0 - math.abs(altitude - Ozone.Height) / Ozone.Thickness);

				rayScattering = rayDensity * Rayleigh.Color;
				mieScattering = mieDensity * Mie.Color;

				return rayScattering + Rayleigh.Absorb * rayDensity + mieScattering + Mie.Absorb * mieDensity + Ozone.Color * ozoneDensity;
			}

			private double3 SGT_SphereTest(double3 ray, double3 rayD, double radius)
			{
				var B = -math.dot(ray, rayD);
				var C = math.dot(ray, ray) - radius * radius;
				var D = B * B - C;
				var E = math.sqrt(math.max(D, 0.0));
				return new double3(B - E, B + E, D);
			}

			private double3 GetTransmittance(double3 rayPos, double3 rayDir)
			{
				var eyeHeight  = math.length(rayPos);

				if (eyeHeight >= PlanetRadius)
				{
					var up         = math.normalize(rayPos);
					var altitude01 = math.saturate(math.unlerp(PlanetRadius, PlanetRadius + AtmosphereHeight, eyeHeight));
					var sun01      = 0.5 + 0.5 * math.dot(rayDir, up);
		
					return Sample_Linear_Clamp(LutPixels, LutSize, LutSize * new double2(sun01, altitude01)).xyz;
				}
				
				var stepCount     = 16;
				var rayMax        = SGT_SphereTest(rayPos, rayDir, PlanetRadius + AtmosphereHeight).y;
				var rayStep       = rayMax / stepCount;
				var expMul        = rayStep / (PlanetRadius + AtmosphereHeight);
				var rayT          = rayStep * 0.5;
				var transmittance = new double3(1.0, 1.0, 1.0);

				for (var i = 0; i < stepCount; i++)
				{
					double3 rayScattering, mieScattering;

					transmittance *= math.exp(-SGT_GetScattering(rayPos + rayDir * rayT, out rayScattering, out mieScattering) * expMul);

					rayT += rayStep;
				}

				return transmittance;
			}

			private void SGT_March(double3 rayPos, double3 rayDir, double3 sunDir, double2 range, int stepCount, ref double3 transmittance, ref double4 radiance)
			{
				var rayStep = (range.y - range.x) / stepCount;
				var expMul = rayStep / (PlanetRadius + AtmosphereHeight);
				var t      = range.x + rayStep * 0.5;

				for (var i = 0; i < stepCount; i++)
				{
					var pos = rayPos + rayDir * t;

					double3 rayScattering, mieScattering;

					var extinction = SGT_GetScattering(pos, out rayScattering, out mieScattering);

					var sampleTransmittance = math.exp(-extinction * expMul);

					var sunTransmittance = GetTransmittance(pos, sunDir);

					var rayInScattering = rayScattering * sunTransmittance;
					var mieInScattering = mieScattering * sunTransmittance;

					var rayIntegral = (rayInScattering - rayInScattering * sampleTransmittance) / math.max(extinction, 1e-12);
					var mieIntegral = (mieInScattering - mieInScattering * sampleTransmittance) / math.max(extinction, 1e-12);

					radiance.xyz += rayIntegral * transmittance;
					radiance.w   += math.dot(mieIntegral * transmittance, 1.0 / 3.0);

					transmittance *= sampleTransmittance;

					t += rayStep;
				}
			}

			private double4 SGT_March(double3 rayPos, double3 rayDir, double3 sunDir)
			{
				var innerHit      = SGT_SphereTest(rayPos, rayDir, PlanetRadius);
				var outerHit      = SGT_SphereTest(rayPos, rayDir, PlanetRadius + AtmosphereHeight);
				var transmittance = new double3(1.0, 1.0, 1.0);
				var radiance      = new double4(0.0, 0.0, 0.0, 0.0);

				if (innerHit.z > 0.0 && innerHit.x > 0.0)
				{
					SGT_March(rayPos, rayDir, sunDir, new double2(       0.0, innerHit.x), 32, ref transmittance, ref radiance);
					SGT_March(rayPos, rayDir, sunDir, new double2(innerHit.x, innerHit.y),  1, ref transmittance, ref radiance);
					SGT_March(rayPos, rayDir, sunDir, new double2(innerHit.y, outerHit.y), 16, ref transmittance, ref radiance);
				}
				else
				{
					SGT_March(rayPos, rayDir, sunDir, new double2(0.0f, outerHit.y), 32, ref transmittance, ref radiance);
				}

				return radiance;
			}

			private double3 SGT_GetRayDir(double sun01, double eyeHeight)
			{
				var horizonAngleFromDown = -math.acos(PlanetRadius / eyeHeight);

				var rayAng = 0.0;
				var power = 2.0;

				if (sun01 < 0.5)
				{
					var t = sun01 / 0.5;
					rayAng = math.lerp(-math.PI_DBL * 0.5, horizonAngleFromDown, 1.0 - math.pow(1.0 - t, power));
				}
				else
				{
					var t = (sun01 - 0.5) / 0.5;
					rayAng = math.lerp(horizonAngleFromDown, math.PI_DBL * 0.5, math.pow(t, power));
				}

				return new double3(0.0, math.sin(rayAng), math.cos(rayAng));
			}

			public void Execute(int index)
			{
				var x = index % Size.x;
				var y = (index / Size.x) % Size.y;
				var z = index / (Size.x * Size.y);

				var pitch01    = x / (Size.x - 1.0) * 0.99999;
				var altitude01 = y / (Size.y - 1.0) + 0.00001;
				var sun01      = z / (Size.z - 1.0) * 0.99999;

				var eyeHeight = math.lerp(PlanetRadius, PlanetRadius + AtmosphereHeight, altitude01);

				var rayPos = new double3(0.0, eyeHeight, 0.0);

				var rayDir = SGT_GetRayDir(pitch01, eyeHeight);

				var sunDir = SGT_GetRayDir(sun01, eyeHeight);

				Pixels[index] = (float4)SGT_March(rayPos, rayDir, sunDir);
			}
		}

		[BurstCompile]
		private struct InterpolateJob : IJob
		{
			[ReadOnly] public int StepSize;
			[ReadOnly] public int StepIndex;

			public NativeArray<float4> Pixels;

			public void Execute()
			{
				var length = Pixels.Length;

				for (var i = 0; i < length; i++)
				{
					var subIndex = i % StepSize;

					if (subIndex > StepIndex)
					{
						var chunkStart = i - subIndex;
						var leftIndex  = chunkStart + StepIndex;
						var rightIndex = chunkStart + (StepSize - 1);
						var blendIndex = (float)(subIndex - StepIndex) / (StepSize - 1 - StepIndex);

						Pixels[i] = math.lerp(Pixels[leftIndex], Pixels[rightIndex], blendIndex);
					}
				}
			}
		}

		[BurstCompile]
		private struct TransmittanceJob : IJobParallelFor
		{
			[ReadOnly] public int2   Size;
			[ReadOnly] public double PlanetRadius;
			[ReadOnly] public double AtmosphereHeight;
			[ReadOnly] public double AltitudeScale;
			[ReadOnly] public double Density;

			[ReadOnly] public ParticleData Rayleigh; // (0.175, 0.409, 1.000) * 33.10,  8.0km, 0.0,  0km
			[ReadOnly] public ParticleData Mie;      // (1.000, 1.000, 1.000) * 3.996,  1.2km, 4.4,  0km
			[ReadOnly] public ParticleData Ozone;    // (0.345, 1.000, 0.045) * 1.881, 25.0km, 0.0, 15km

			[WriteOnly] public NativeArray<float4> Data;

			private double3 SGT_GetScattering(double3 pos, out double3 rayScattering, out double3 mieScattering)
			{
				var altitude     = math.max(0.0f, math.length(pos) - PlanetRadius);
				var rawR         = math.exp(-altitude / Rayleigh.Height);
				var topR         = math.exp(-AtmosphereHeight / Rayleigh.Height);
				var rayDensity   = (rawR - topR) / (1.0 - topR);
				var rawM         = math.exp(-altitude / Mie.Height);
				var topM         = math.exp(-AtmosphereHeight / Mie.Height);
				var mieDensity   = (rawM - topM) / (1.0 - topM);
				var ozoneDensity = math.max(0.0, 1.0 - math.abs(altitude - Ozone.Height) / Ozone.Thickness);

				rayScattering = rayDensity * Rayleigh.Color;
				mieScattering = mieDensity * Mie.Color;

				return rayScattering + Rayleigh.Absorb * rayDensity + mieScattering + Mie.Absorb * mieDensity + Ozone.Color * ozoneDensity;
			}

			private double3 SGT_SphereTest(double3 ray, double3 rayD, double radius)
			{
				var B = -math.dot(ray, rayD);
				var C = math.dot(ray, ray) - radius * radius;
				var D = B * B - C;
				var E = math.sqrt(math.max(D, 0.0));
				return new double3(B - E, B + E, D);
			}

			private double3 SGT_March(double3 rayPos, double3 rayDir)
			{
				var stepCount     = 64;
				var rayMax        = SGT_SphereTest(rayPos, rayDir, PlanetRadius + AtmosphereHeight).y;
				var rayStep       = rayMax / stepCount;
				var expMul        = rayStep / (PlanetRadius + AtmosphereHeight);
				var rayT          = rayStep * 0.5;
				var transmittance = new double3(1.0, 1.0, 1.0);

				for (var i = 0; i < stepCount; i++)
				{
					double3 rayScattering, mieScattering;

					transmittance *= math.exp(-SGT_GetScattering(rayPos + rayDir * rayT, out rayScattering, out mieScattering) * expMul);

					rayT += rayStep;
				}

				return transmittance;
			}

			public void Execute(int index)
			{
				var x = index % Size.x;
				var y = (index / Size.x) % Size.y;

				var ray01      = x / (Size.x - 1.0) * 0.99999;
				var altitude01 = y / (Size.y - 1.0) + 0.00001;

				var eyeHeight   = math.lerp(PlanetRadius, PlanetRadius + AtmosphereHeight, altitude01);
				var rayPos      = new double3(0.0, eyeHeight, 0.0);
				var sunCosTheta = 2.0 * ray01 - 1.0;
				var sunTheta    = math.acos(sunCosTheta);
				var sunDir      = math.normalize(new double3(0.0, sunCosTheta, -math.sin(sunTheta)));

				Data[index] = new float4((float3)SGT_March(rayPos, sunDir), 0.0f);
			}
		}

		[BurstCompile]
		struct LightingJob : IJobParallelFor
		{
			[ReadOnly] public int                 Blur;
			[ReadOnly] public int2                Size;
			[ReadOnly] public NativeArray<float4> Input;

			[WriteOnly] public NativeArray<float4> Output;

			public void Execute(int index)
			{
				var x = index % Size.x;
				var y = (index / Size.x) % Size.y;
				var o = y * Size.x;

				var sum    = Input[o + x];
				var count  = 1;

				for (var i = 1; i <= Blur; i++)
				{
					var xa = math.clamp(x - i, 0, Size.x - 1);
					var xb = math.clamp(x + i, 0, Size.x - 1);

					sum.xyz += Input[xa + y * Size.x].xyz;
					sum.xyz += Input[xb + y * Size.x].xyz;

					count += 2;
				}

				Output[index] = (float4)new double4(sum.xyz / count, 1.0);
			}
		}

		private void ScheduleTransmittanceAndLighting(int batches)
		{
			var transmittanceJob = new TransmittanceJob
			{
				PlanetRadius     = innerMeshRadius,
				AtmosphereHeight = height,
				AltitudeScale    = (innerMeshRadius + height) / height,
				Density          = density,
				Size             = new int2(transmittanceLut.width, transmittanceLut.height),
				Data             = transmittanceLut.GetPixelData<float4>(0),
				Rayleigh         = new ParticleData { Height = height * rayleighHeight, Color = rayleighMultiplier * new double3(rayleighColor.r, rayleighColor.g, rayleighColor.b), Absorb = 0.0 },
				Mie              = new ParticleData { Height = height * mieHeight, Color = mieMultiplier * new double3(1.0, 1.0, 1.0), Absorb = mieAbsorb },
				Ozone            = new ParticleData { Height = height * ozoneHeight, Thickness = height * ozoneThickness, Color = ozoneMultiplier * new double3(ozoneColor.r, ozoneColor.g, ozoneColor.b) }
			};

			jobHandle = transmittanceJob.Schedule(transmittanceLut.width * transmittanceLut.height, transmittanceLut.width * transmittanceLut.height / batches, jobHandle);

			var lightingJob = new LightingJob
			{
				Input  = transmittanceLut.GetPixelData<float4>(0),
				Size   = new int2(transmittanceLut.width, transmittanceLut.height),
				Blur   = (int)math.round(lightingLut.width * math.saturate(height / innerMeshRadius)),
				Output = lightingLut.GetPixelData<float4>(0)
			};

			jobHandle = lightingJob.Schedule(lightingLut.width * lightingLut.height, lightingLut.width * lightingLut.height / batches, jobHandle);
		}

		private void ScheduleRadiance(int mip, int batches)
		{
			var mipSize     = GetMipSize(new int3(radianceLut.width, radianceLut.height, radianceLut.depth), mip);
			var radianceJob = new RadianceJob
			{
				PlanetRadius     = innerMeshRadius,
				AtmosphereHeight = height,
				Density          = density,
				Size             = mipSize,
				Pixels           = radianceLut.GetPixelData<float4>(mip),
				Rayleigh         = new ParticleData { Height = height * rayleighHeight, Color = rayleighMultiplier * new double3(rayleighColor.r, rayleighColor.g, rayleighColor.b), Absorb = 0.0 },
				Mie              = new ParticleData { Height = height * mieHeight, Color = mieMultiplier * new double3(1.0, 1.0, 1.0), Absorb = mieAbsorb },
				Ozone            = new ParticleData { Height = height * ozoneHeight, Thickness = height * ozoneThickness, Color = ozoneMultiplier * new double3(ozoneColor.r, ozoneColor.g, ozoneColor.b) },
				LutPixels        = transmittanceLut.GetPixelData<float4>(0),
				LutSize          = new int2(transmittanceLut.width, transmittanceLut.height)
			};

			jobHandle  = radianceJob.Schedule(mipSize.x * mipSize.y * mipSize.z, mipSize.x * mipSize.y * mipSize.z / batches, jobHandle);
			jobRunning = true;
		}
	}
}
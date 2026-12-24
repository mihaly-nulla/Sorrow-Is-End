using System.Collections.Generic;
using Unity.Collections;
using Unity.Mathematics;
using UnityEngine;

namespace SpaceGraphicsToolkit.Landscape
{
	public partial class SgtLandscape
	{
		private struct FeatureBuffer
		{
			private const int ROW_COUNT = 12;

			private Texture2D           texture;
			private NativeArray<float4> pixels;
			private int                 capacity;
			private bool                dirty;

			private static readonly int _CwFeatureTex = Shader.PropertyToID("_CwFeatureTex");

			public void EnsureCapacity(int requiredWidth)
			{
				var targetWidth = math.max(64, math.ceilpow2(requiredWidth));

				if (texture != null && capacity >= targetWidth) return;

				var oldPixels   = pixels;
				var oldCapacity = capacity;

				if (texture != null) DestroyImmediate(texture);

				capacity = targetWidth;
				pixels   = new NativeArray<float4>(capacity * ROW_COUNT, Allocator.Persistent, NativeArrayOptions.ClearMemory);

				if (oldPixels.IsCreated)
				{
					for (var row = 0; row < ROW_COUNT; row++)
					{
						NativeArray<float4>.Copy(oldPixels, row * oldCapacity, pixels, row * capacity, oldCapacity);
					}
					oldPixels.Dispose();
				}

				texture = new Texture2D(capacity, ROW_COUNT, TextureFormat.RGBAFloat, false, true) {
					filterMode = FilterMode.Point,
					wrapMode   = TextureWrapMode.Clamp,
					hideFlags  = HideFlags.DontSave
				};
				dirty = true;
			}

			public void SetFeature(int index, FeatureData d, bool isGlobalDetail)
			{
				pixels[0 * capacity + index] = d.A;
				pixels[1 * capacity + index] = d.B;
				pixels[2 * capacity + index] = d.C;
				pixels[3 * capacity + index] = d.D;
				pixels[4 * capacity + index] = d.E;

				if (isGlobalDetail)
				{
					pixels[5 * capacity + index] = d.Layer;
				}
				else
				{
					pixels[5 * capacity + index] = d.Matrix.GetRow(0);
					pixels[6 * capacity + index] = d.Matrix.GetRow(1);
					pixels[7 * capacity + index] = d.Matrix.GetRow(2);
				}

				dirty = true;
			}

			public void SetHole(int index, float shape, Matrix4x4 m)
			{
				pixels[ 8 * capacity + index] = m.GetRow(0);
				pixels[ 9 * capacity + index] = m.GetRow(1);
				pixels[10 * capacity + index] = m.GetRow(2);
				pixels[11 * capacity + index] = new float4(shape, 0.0f, 0.0f, 0.0f);

				dirty = true;
			}

			public void Apply(Material mat)
			{
				if (mat == null || texture == null) return;

				if (dirty)
				{
					texture.SetPixelData(pixels, 0);
					texture.Apply(false, false);
					dirty = false;
				}

				mat.SetTexture(_CwFeatureTex, texture);
			}

			public void Dispose()
			{
				if (texture != null) { DestroyImmediate(texture); texture = null; }
				if (pixels.IsCreated) pixels.Dispose();

				capacity = 0;
				dirty    = false;
			}
		}

		[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
		public struct Color16
		{
			public byte r, g;
			public Color16(byte newR, byte newG) { r = newR; g = newG; }
		}

		[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
		public struct Color24
		{
			public byte r, g, b;
			public Color24(byte newR, byte newG, byte newB) { r = newR; g = newG; b = newB; }
		}

		[System.Runtime.InteropServices.StructLayout(System.Runtime.InteropServices.LayoutKind.Sequential)]
		public struct Vertex
		{
			public float3 Position;
			public float4 Texcoord;
		}

		/// <summary>This struct allows you to load an alpha/opacity/mask Texture2D into an easily readable format.</summary>
		public struct MaskData
		{
			public NativeArray<byte> Data;
			public int2              Size;
			public int               Stride;
			public bool              Created;

			public void Create(Texture2D opacityTex)
			{
				if (opacityTex != null && opacityTex.isReadable)
				{
					Data    = opacityTex.GetPixelData<byte>(0);
					Size    = new int2(opacityTex.width, opacityTex.height);
					Created = false;
				}
				else
				{
					Data    = new NativeArray<byte>(1, Allocator.Persistent, NativeArrayOptions.ClearMemory);
					Size    = new int2(1, 1);
					Created = true;
					Data[0] = 255;
				}

				Stride = Data.Length / (Size.x * Size.y);
			}

			public void Dispose()
			{
				if (Created) Data.Dispose();
			}
		}

		/// <summary>This struct allows you to load a height Texture2D into an easily readable format.</summary>
		public struct HeightData
		{
			public NativeArray<byte>   Data08;
			public NativeArray<ushort> Data16;
			public int2                Size;
			public float2              Range;
			public bool                Created08;
			public bool                Created16;

			public void Create(Texture2D heightTex, float heightMidpoint, float heightScale)
			{
				Range = new float2(-heightScale * heightMidpoint, heightScale);

				if (heightTex != null && heightTex.isReadable)
				{
					if (heightTex.format == TextureFormat.R16)
					{
						Data16 = heightTex.GetPixelData<ushort>(0); Size = new int2(heightTex.width, heightTex.height); Created16 = false;
						Data08 = new NativeArray<byte>(0, Allocator.Persistent, NativeArrayOptions.ClearMemory); Created08 = true;
						return;
					}

					if (heightTex.format == TextureFormat.R8 || heightTex.format == TextureFormat.Alpha8)
					{
						Data08 = heightTex.GetPixelData<byte>(0); Size = new int2(heightTex.width, heightTex.height); Created08 = false;
						Data16 = new NativeArray<ushort>(0, Allocator.Persistent, NativeArrayOptions.ClearMemory); Created16 = true;
						return;
					}
				}

				Data08 = new NativeArray<byte>(1, Allocator.Persistent, NativeArrayOptions.ClearMemory);
				Data16 = new NativeArray<ushort>(1, Allocator.Persistent, NativeArrayOptions.ClearMemory);
				Size   = new int2(1, 1);
				Created08 = Created16 = true;
			}

			public void Dispose()
			{
				if (Created08) { Data08.Dispose(); Created08 = false; }
				if (Created16) { Data16.Dispose(); Created16 = false; }
			}
		}

		public class CachedTopologyData
		{
			public RenderTexture Texture;
			public int2          Size;

			private Texture sourceTexture;
			private int     referenceCount;

			private static Dictionary<Texture, CachedTopologyData> cache = new Dictionary<Texture, CachedTopologyData>();

			private static Material material;

			private static readonly int _CwHeightTex  = Shader.PropertyToID("_CwHeightTex");
			private static readonly int _CwHeightSize = Shader.PropertyToID("_CwHeightSize");

			public static void ClearAll()
			{
				foreach (var pair in cache)
				{
					if (pair.Value.Texture != null)
					{
						DestroyImmediate(pair.Value.Texture);
						pair.Value.Texture = null;
					}
				}
				cache.Clear();

				if (material != null)
				{
					DestroyImmediate(material);
					material = null;
				}
			}

			public static CachedTopologyData TryCreate(Texture heightTex)
			{
				if (heightTex == null) heightTex = Texture2D.blackTexture;

				if (cache.TryGetValue(heightTex, out var instance) == false || (instance.Texture == null && cache.Remove(heightTex)))
				{
					instance = new CachedTopologyData(heightTex);
					cache.Add(heightTex, instance);
				}

				instance.referenceCount++;
				return instance;
			}

			private CachedTopologyData(Texture heightTex)
			{
				sourceTexture = heightTex;

				if (material == null)
				{
					material = new Material(Shader.Find("Hidden/SgtTopology")) { hideFlags = HideFlags.DontSave };
				}

				var mips = (int)Mathf.Floor(Mathf.Log(Mathf.Max(heightTex.width, heightTex.height), 2)) + 1;

				Size    = new int2(heightTex.width, heightTex.height);
				Texture = new RenderTexture(Size.x, Size.y, 0, RenderTextureFormat.ARGBHalf, mips) {
					useMipMap        = true,
					autoGenerateMips = false,
					hideFlags        = HideFlags.DontSave,
					filterMode       = FilterMode.Bilinear,
					wrapModeU        = heightTex.wrapModeU,
					wrapModeV        = heightTex.wrapModeV
				};
				Texture.Create();

				material.SetTexture(_CwHeightTex, heightTex);
				material.SetVector(_CwHeightSize, new Vector2(Size.x, Size.y));

				var oldActive = RenderTexture.active;
				Graphics.Blit(default(Texture), Texture, material, 0);
				RenderTexture.active = oldActive;

				Texture.GenerateMips();
			}

			public void TryDispose()
			{
				if (--referenceCount > 0) return;

				DestroyImmediate(Texture);
				Texture = null;

				if (sourceTexture != null)
				{
					cache.Remove(sourceTexture);
					sourceTexture = null;
				}

				if (cache.Count == 0 && material != null)
				{
					DestroyImmediate(material);
					material = null;
				}
			}
		}

		/// <summary>This struct allows you to load a height Texture2D into a height/slope RenderTexture for GPU use.</summary>
		public struct TopologyData
		{
			public RenderTexture Texture;
			public float2        Size;
			public float3        Data;
			public float2        Range;

			private CachedTopologyData cachedData;

			public void Create(Texture heightTex, float heightMid, float heightRange, float2 size, float strata)
			{
				CreateShared(heightTex, heightMid, heightRange, size * new float2(2.0f, 2.0f), strata);
			}

			public void CreateSphere(Texture heightTex, float heightMid, float heightRange, float radius, float strata)
			{
				CreateShared(heightTex, heightMid, heightRange, new float2(math.PI * radius) * new float2(4.0f, 2.0f), strata);
			}

			public void Dispose()
			{
				cachedData.TryDispose();
				cachedData = null;
			}

			private void CreateShared(Texture heightTex, float heightMid, float heightRange, float2 scale, float strata)
			{
				cachedData = CachedTopologyData.TryCreate(heightTex);
				Texture    = cachedData.Texture;
				Size       = cachedData.Size;
				Data       = new float3(scale / Size / heightRange, strata);
				Range      = new float2(-heightRange * heightMid, heightRange);
			}
		}
	}
}
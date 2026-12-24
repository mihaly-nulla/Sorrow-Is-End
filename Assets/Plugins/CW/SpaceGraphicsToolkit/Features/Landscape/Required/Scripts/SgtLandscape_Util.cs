using Unity.Collections;
using Unity.Mathematics;

namespace SpaceGraphicsToolkit.Landscape
{
	public partial class SgtLandscape
	{
		private enum SampleWrapMode
		{
			Wrap,
			WrapX,
			Clamp
		}

		private static float4 Cubic_Normalized(float v)
		{
			var n = new float4(1.0f, 2.0f, 3.0f, 4.0f) - v;
			var s = n * n * n;
			var x = s.x;
			var y = s.y - 4.0f * s.x;
			var z = s.z - 4.0f * s.y + 6.0f * s.x;

			return new float4(x, y, z, 6.0f - x - y - z) / 6.0f;
		}

		private static double2 DirectionToUV(double3 direction)
		{
			var u = (math.PI * 1.5 - math.atan2(direction.x, direction.z)) / (math.PI * 2.0);
			var v = (math.asin(direction.y) + math.PI * 0.5) / math.PI;
			return new double2(u, v);
		}

		private static float Sample_Mode(NativeArray<ushort> data, int2 size, long x, long y, SampleWrapMode mode)
		{
			switch (mode)
			{
				case SampleWrapMode.WrapX: return Sample_WrapX(data, size, x, y);
				case SampleWrapMode.Clamp: return Sample_Clamp(data, size, x, y);
				default:                   return Sample_Wrap(data, size, x, y);
			}
		}

		private static float Sample_Mode(NativeArray<byte> data, int2 size, long x, long y, SampleWrapMode mode)
		{
			switch (mode)
			{
				case SampleWrapMode.WrapX: return Sample_WrapX(data, size, x, y);
				case SampleWrapMode.Clamp: return Sample_Clamp(data, size, x, y);
				default:                   return Sample_Wrap(data, size, x, y);
			}
		}

		private static float Sample_Cubic_Internal(NativeArray<ushort> data, int2 size, double2 uv, SampleWrapMode mode)
		{
			var pixelCoords = uv * size - 0.5;
			var x           = (long)math.floor(pixelCoords.x);
			var y           = (long)math.floor(pixelCoords.y);
			var weightsX    = Cubic_Normalized((float)(pixelCoords.x - x));
			var weightsY    = Cubic_Normalized((float)(pixelCoords.y - y));
			var rowA        = new float4(Sample_Mode(data, size, x - 1, y - 1, mode), Sample_Mode(data, size, x, y - 1, mode), Sample_Mode(data, size, x + 1, y - 1, mode), Sample_Mode(data, size, x + 2, y - 1, mode));
			var rowB        = new float4(Sample_Mode(data, size, x - 1, y    , mode), Sample_Mode(data, size, x, y    , mode), Sample_Mode(data, size, x + 1, y    , mode), Sample_Mode(data, size, x + 2, y    , mode));
			var rowC        = new float4(Sample_Mode(data, size, x - 1, y + 1, mode), Sample_Mode(data, size, x, y + 1, mode), Sample_Mode(data, size, x + 1, y + 1, mode), Sample_Mode(data, size, x + 2, y + 1, mode));
			var rowD        = new float4(Sample_Mode(data, size, x - 1, y + 2, mode), Sample_Mode(data, size, x, y + 2, mode), Sample_Mode(data, size, x + 1, y + 2, mode), Sample_Mode(data, size, x + 2, y + 2, mode));

			return math.dot(new float4(math.dot(rowA, weightsX), math.dot(rowB, weightsX), math.dot(rowC, weightsX), math.dot(rowD, weightsX)), weightsY);
		}

		private static float Sample_Cubic_Internal(NativeArray<byte> data, int2 size, double2 uv, SampleWrapMode mode)
		{
			var pixelCoords = uv * size - 0.5;
			var x           = (long)math.floor(pixelCoords.x);
			var y           = (long)math.floor(pixelCoords.y);
			var weightsX    = Cubic_Normalized((float)(pixelCoords.x - x));
			var weightsY    = Cubic_Normalized((float)(pixelCoords.y - y));
			var rowA        = new float4(Sample_Mode(data, size, x - 1, y - 1, mode), Sample_Mode(data, size, x, y - 1, mode), Sample_Mode(data, size, x + 1, y - 1, mode), Sample_Mode(data, size, x + 2, y - 1, mode));
			var rowB        = new float4(Sample_Mode(data, size, x - 1, y    , mode), Sample_Mode(data, size, x, y    , mode), Sample_Mode(data, size, x + 1, y    , mode), Sample_Mode(data, size, x + 2, y    , mode));
			var rowC        = new float4(Sample_Mode(data, size, x - 1, y + 1, mode), Sample_Mode(data, size, x, y + 1, mode), Sample_Mode(data, size, x + 1, y + 1, mode), Sample_Mode(data, size, x + 2, y + 1, mode));
			var rowD        = new float4(Sample_Mode(data, size, x - 1, y + 2, mode), Sample_Mode(data, size, x, y + 2, mode), Sample_Mode(data, size, x + 1, y + 2, mode), Sample_Mode(data, size, x + 2, y + 2, mode));

			return math.dot(new float4(math.dot(rowA, weightsX), math.dot(rowB, weightsX), math.dot(rowC, weightsX), math.dot(rowD, weightsX)), weightsY);
		}

		private static float Sample_Linear_Internal(NativeArray<ushort> data, int2 size, double2 pixel, SampleWrapMode mode)
		{
			var fracX = (float)((pixel.x % 1.0 + 1.0) % 1.0);
			var fracY = (float)((pixel.y % 1.0 + 1.0) % 1.0);
			var x     = (long)math.floor(pixel.x % size.x);
			var y     = (long)math.floor(pixel.y % size.y);

			var b0 = math.lerp(Sample_Mode(data, size, x, y    , mode), Sample_Mode(data, size, x + 1, y    , mode), fracX);
			var t0 = math.lerp(Sample_Mode(data, size, x, y + 1, mode), Sample_Mode(data, size, x + 1, y + 1, mode), fracX);

			return math.lerp(b0, t0, fracY);
		}

		private static float Sample_Linear_Internal(NativeArray<byte> data, int2 size, double2 pixel, SampleWrapMode mode)
		{
			var fracX = (float)((pixel.x % 1.0 + 1.0) % 1.0);
			var fracY = (float)((pixel.y % 1.0 + 1.0) % 1.0);
			var x     = (long)math.floor(pixel.x % size.x);
			var y     = (long)math.floor(pixel.y % size.y);

			var b0 = math.lerp(Sample_Mode(data, size, x, y    , mode), Sample_Mode(data, size, x + 1, y    , mode), fracX);
			var t0 = math.lerp(Sample_Mode(data, size, x, y + 1, mode), Sample_Mode(data, size, x + 1, y + 1, mode), fracX);

			return math.lerp(b0, t0, fracY);
		}

		public static float Sample_Point(NativeArray<ushort> data, int2 size, int x, int y)
		{
			return data[x + y * size.x] / 65535.0f;
		}

		public static float Sample_Cubic_Equirectangular(NativeArray<ushort> data, int2 size, double3 direction)
		{
			return Sample_Cubic_Internal(data, size, DirectionToUV(direction), SampleWrapMode.WrapX);
		}

		public static float Sample_Cubic_Equirectangular(NativeArray<byte> data, int2 size, double3 direction)
		{
			return Sample_Cubic_Internal(data, size, DirectionToUV(direction), SampleWrapMode.WrapX);
		}

		public static float Sample_Cubic(NativeArray<ushort> data, int2 size, double2 uv)
		{
			return Sample_Cubic_Internal(data, size, uv, SampleWrapMode.Wrap);
		}

		public static float Sample_Cubic(NativeArray<byte> data, int2 size, double2 uv)
		{
			return Sample_Cubic_Internal(data, size, uv, SampleWrapMode.Wrap);
		}

		public static float Sample_Cubic_WrapX(NativeArray<ushort> data, int2 size, double2 uv)
		{
			return Sample_Cubic_Internal(data, size, uv, SampleWrapMode.WrapX);
		}

		public static float Sample_Cubic_WrapX(NativeArray<byte> data, int2 size, double2 uv)
		{
			return Sample_Cubic_Internal(data, size, uv, SampleWrapMode.WrapX);
		}

		public static float Sample_Linear(NativeArray<ushort> data, int2 size, double2 pixel)
		{
			return Sample_Linear_Internal(data, size, pixel, SampleWrapMode.Wrap);
		}

		public static float Sample_Linear(NativeArray<byte> data, int2 size, double2 pixel)
		{
			return Sample_Linear_Internal(data, size, pixel, SampleWrapMode.Wrap);
		}

		public static float Sample_Linear_WrapX(NativeArray<ushort> data, int2 size, double2 uv)
		{
			return Sample_Linear_Internal(data, size, uv * size - 0.5, SampleWrapMode.WrapX);
		}

		public static float Sample_Linear_WrapX(NativeArray<byte> data, int2 size, double2 uv)
		{
			return Sample_Linear_Internal(data, size, uv * size - 0.5, SampleWrapMode.WrapX);
		}

		public static float Sample_Linear_Clamp(NativeArray<ushort> data, int2 size, double2 pixel)
		{
			return Sample_Linear_Internal(data, size, pixel, SampleWrapMode.Clamp);
		}

		public static float Sample_Linear_Clamp(NativeArray<byte> data, int2 size, double2 pixel)
		{
			return Sample_Linear_Internal(data, size, pixel, SampleWrapMode.Clamp);
		}

		public static float Sample_WrapX(NativeArray<ushort> data, int2 size, long x, long y)
		{
			x = (x % size.x + size.x) % size.x;
			y = math.clamp(y, 0, size.y - 1);

			return data[(int)x + (int)y * size.x] / 65535.0f;
		}

		public static float Sample_WrapX(NativeArray<byte> data, int2 size, long x, long y)
		{
			x = (x % size.x + size.x) % size.x;
			y = math.clamp(y, 0, size.y - 1);

			return data[(int)x + (int)y * size.x] / 255.0f;
		}

		public static float Sample_Clamp(NativeArray<ushort> data, int2 size, long x, long y)
		{
			x = math.clamp(x, 0, size.x - 1);
			y = math.clamp(y, 0, size.y - 1);

			return data[(int)x + (int)y * size.x] / 65535.0f;
		}

		public static float Sample_Clamp(NativeArray<byte> data, int2 size, long x, long y)
		{
			x = math.clamp(x, 0, size.x - 1);
			y = math.clamp(y, 0, size.y - 1);

			return data[(int)x + (int)y * size.x] / 255.0f;
		}

		public static float Sample_Wrap(NativeArray<ushort> data, int2 size, long x, long y)
		{
			x = (x % size.x + size.x) % size.x;
			y = (y % size.y + size.y) % size.y;

			return data[(int)x + (int)y * size.x] / 65535.0f;
		}

		public static float Sample_Wrap(NativeArray<byte> data, int2 size, long x, long y)
		{
			x = (x % size.x + size.x) % size.x;
			y = (y % size.y + size.y) % size.y;

			return data[(int)x + (int)y * size.x] / 255.0f;
		}

		public static double4 GetEquirectangularCoord(double3 direction)
		{
			var u = math.atan2(direction.z, direction.x) / (math.PI_DBL * 2.0) + 0.5;
			var v = math.asin(direction.y) / math.PI_DBL + 0.5;
			var w = direction.y * 0.3 + 0.5;

			return new double4(u, v, u, w);
		}
	}
}
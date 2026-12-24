using UnityEngine;

namespace SpaceGraphicsToolkit.Landscape
{
	/// <summary>This component can be added alongside a terrain to benchmark how long it takes to generate.</summary>
	[RequireComponent(typeof(SgtLandscape))]
	[AddComponentMenu("Space Graphics Toolkit/SGT Landscape Benchmark")]
	public class SgtLandscapeBenchmark : MonoBehaviour
	{
		public enum ModeType
		{
			Startup,
			Movement
		}

		/// <summary>The benchmark mode used to measure terrain generation performance.</summary>
		public ModeType Mode { set { mode = value; } get { return mode; } } [SerializeField] private ModeType mode = ModeType.Startup;

		/// <summary>The delay in seconds before movement begins.</summary>
		public float MovementPause { set { movementPause = value; } get { return movementPause; } } [SerializeField] private float movementPause = 2.0f;

		/// <summary>The forward movement speed in units per second.</summary>
		public float MovementSpeed { set { movementSpeed = value; } get { return movementSpeed; } } [SerializeField] private float movementSpeed = 100.0f;

		/// <summary>The duration in seconds of the movement benchmark.</summary>
		public float MovementDuration { set { movementDuration = value; } get { return movementDuration; } } [SerializeField] private float movementDuration = 10.0f;

		/// <summary>The transform that will be moved during the Movement benchmark. If null, the main camera will be used.</summary>
		public Transform MovementTarget { set { movementTarget = value; } get { return movementTarget; } } [SerializeField] private Transform movementTarget;

		[System.NonSerialized] private System.Diagnostics.Stopwatch benchmark;
		[System.NonSerialized] private SgtLandscape                 parent;
		[System.NonSerialized] private float                        elapsedTime;
		[System.NonSerialized] private float                        activeMoveTime;
		[System.NonSerialized] private int                          frameCount;
		[System.NonSerialized] private bool                         completed;

		protected virtual void OnEnable()
		{
			parent         = GetComponent<SgtLandscape>();
			benchmark      = null;
			elapsedTime    = 0.0f;
			activeMoveTime = 0.0f;
			frameCount     = 0;
			completed      = false;
		}

		protected virtual void Update()
		{
			if (mode != ModeType.Movement || completed == true || parent.IsActivated == false)
			{
				return;
			}

			var dt = Time.unscaledDeltaTime;

			elapsedTime += dt;

			if (elapsedTime < movementPause)
			{
				return;
			}

			var target = movementTarget != null ? movementTarget : (Camera.main != null ? Camera.main.transform : null);

			if (target != null)
			{
				target.position += target.forward * (movementSpeed * dt);
			}

			activeMoveTime += dt;
			frameCount     += 1;

			if (activeMoveTime >= movementDuration)
			{
				completed = true;

				var avgFps = activeMoveTime > 0.0f ? frameCount / activeMoveTime : 0.0f;

				Debug.Log("BENCHMARK: " + name + " averaged " + avgFps.ToString("0.00") + " FPS over " + activeMoveTime.ToString("0.00") + "s (" + frameCount + " frames).");
			}
		}

		protected virtual void LateUpdate()
		{
			if (mode == ModeType.Startup && benchmark == null)
			{
				var prevInitDetail = parent.InitDetail;
				parent.InitDetail  = 0.0f;

				benchmark = System.Diagnostics.Stopwatch.StartNew();

				parent.Rebuild();
				parent.ForceUpdateLOD();

				benchmark.Stop();

				parent.InitDetail = prevInitDetail;

				Debug.Log("BENCHMARK: " + name + " took " + benchmark.ElapsedMilliseconds + "ms to generate.");
			}
		}
	}
}

#if UNITY_EDITOR
namespace SpaceGraphicsToolkit.Landscape
{
	using UnityEditor;

	[CanEditMultipleObjects]
	[CustomEditor(typeof(SgtLandscapeBenchmark))]
	public class SgtLandscapeBenchmark_Editor : CW.Common.CwEditor
	{
		protected override void OnInspector()
		{
			SgtLandscapeBenchmark tgt; SgtLandscapeBenchmark[] tgts; GetTargets(out tgt, out tgts);

			Info("This component will time how long it took to generate the landscape. For this to work best, the landscape's Detail setting should be set to a high value.");

			Separator();

			Draw("mode", "The benchmark mode used to measure terrain generation performance.");

			if (Any(tgts, t => t.Mode == SgtLandscapeBenchmark.ModeType.Movement))
			{
				BeginIndent();
					Draw("movementPause", "The delay in seconds before movement begins.");
					Draw("movementSpeed", "The forward movement speed in units per second.");
					Draw("movementDuration", "The duration in seconds of the movement benchmark.");
					Draw("movementTarget", "The transform that will be moved during the Movement benchmark. If null, the main camera will be used.");
				EndIndent();
			}
		}
	}
}
#endif
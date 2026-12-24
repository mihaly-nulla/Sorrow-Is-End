using System.Linq;
using UnityEngine;
using System.Collections.Generic;

[ExecuteInEditMode]
public class OrbitSimulation : MonoBehaviour
{
    public int SimulationSteps = 1000;
    public float SimulationTimeStep = 0.1f;
    public bool UsePhysicsTimeStep;
    public CelestialBody CentralBody;
    public bool ShowRelativeToBody;
    public float LineThickness = 100;
    public bool UseThickLines;
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        if (Application.isPlaying)
        {
            HideOrbits();
        }
    }

    // Update is called once per frame
    void Update()
    {

        if (!Application.isPlaying)
        {
            DrawOrbits();
        }
    }

    Vector3 CalculateAcceleration(int i, VirtualBody[] virtualBodies)
    {
        Vector3 acceleration = Vector3.zero;
        for (int j = 0; j < virtualBodies.Length; j++)
        {
            if (i == j)
            {
                continue;
            }
            Vector3 forceDir = (virtualBodies[j].position - virtualBodies[i].position).normalized;
            float sqrDst = (virtualBodies[j].position - virtualBodies[i].position).sqrMagnitude;
            acceleration += forceDir * Universe.gravitationalConstant * virtualBodies[j].mass / sqrDst;
        }
        return acceleration;
    }

    void DrawOrbits()
    {
        List<CelestialBody> bodiesList = FindObjectsByType<CelestialBody>(FindObjectsSortMode.None).ToList();
        List<VirtualBody> virtualBodiesList = new List<VirtualBody>(bodiesList.Count);
        var drawPointsNew = new Vector3[bodiesList.Count][];
        CelestialBody[] bodies = FindObjectsByType<CelestialBody>(FindObjectsSortMode.None);
        var virtualBodies = new VirtualBody[bodies.Length];
        var drawPoints = new Vector3[bodies.Length][];
        int referenceFrameIndex = 0;
        Vector3 referenceBodyInitialPosition = Vector3.zero;

        // Initialize virtual bodies (don't want to move the actual bodies)
        for (int i = 0; i < bodiesList.Count; i++)
        {
            virtualBodiesList.Add(new VirtualBody(bodiesList[i]));
            virtualBodies[i] = new VirtualBody(bodies[i]);
            drawPoints[i] = new Vector3[SimulationSteps];

            if (bodiesList[i] == CentralBody && ShowRelativeToBody)
            {
                referenceFrameIndex = i;
                referenceBodyInitialPosition = virtualBodies[i].position;
            }
        }

        // Simulate
        for (int step = 0; step < SimulationSteps; step++)
        {
            Vector3 referenceBodyPosition = (ShowRelativeToBody) ? virtualBodies[referenceFrameIndex].position : Vector3.zero;
            // Update velocities
            for (int i = 0; i < virtualBodies.Length; i++)
            {
                virtualBodies[i].velocity += CalculateAcceleration(i, virtualBodies) * SimulationTimeStep;
            }
            // Update positions
            for (int i = 0; i < virtualBodies.Length; i++)
            {
                Vector3 newPos = virtualBodies[i].position + virtualBodies[i].velocity * SimulationTimeStep;
                virtualBodies[i].position = newPos;
                if (ShowRelativeToBody)
                {
                    var referenceFrameOffset = referenceBodyPosition - referenceBodyInitialPosition;
                    newPos -= referenceFrameOffset;
                }
                if (ShowRelativeToBody && i == referenceFrameIndex)
                {
                    newPos = referenceBodyInitialPosition;
                }

                drawPoints[i][step] = newPos;
            }
        }

        // Draw paths
        for (int bodyIndex = 0; bodyIndex < virtualBodies.Length; bodyIndex++)
        {
            //var pathColour = bodies[bodyIndex].gameObject.GetComponentInChildren<MeshRenderer>().sharedMaterial.color; //
            var pathColor = bodies[bodyIndex].GetComponent<LineRenderer>().startColor;

            if (UseThickLines)
            {
                var lineRenderer = bodies[bodyIndex].gameObject.GetComponentInChildren<LineRenderer>();
                lineRenderer.enabled = true;
                lineRenderer.positionCount = drawPoints[bodyIndex].Length;
                lineRenderer.SetPositions(drawPoints[bodyIndex]);
                lineRenderer.startColor = pathColor;
                lineRenderer.endColor = pathColor;
                lineRenderer.widthMultiplier = LineThickness;
            }
            else
            {
                for (int i = 0; i < drawPoints[bodyIndex].Length - 1; i++)
                {
                    Debug.DrawLine(drawPoints[bodyIndex][i], drawPoints[bodyIndex][i + 1], pathColor);
                }

                // Hide renderer
                var lineRenderer = bodies[bodyIndex].gameObject.GetComponentInChildren<LineRenderer>();
                if (lineRenderer)
                {
                    lineRenderer.enabled = false;
                }
            }

        }
    }

    void HideOrbits()
    {
        CelestialBody[] bodies = FindObjectsByType<CelestialBody>(FindObjectsSortMode.None);

        // Draw paths
        for (int bodyIndex = 0; bodyIndex < bodies.Length; bodyIndex++)
        {
            var lineRenderer = bodies[bodyIndex].gameObject.GetComponentInChildren<LineRenderer>();
            lineRenderer.positionCount = 0;
        }
    }

    void OnValidate()
    {
        SimulationSteps = Mathf.Max(0, SimulationSteps);
        if (UsePhysicsTimeStep)
        {
            SimulationTimeStep = Universe.physicsTimeStep;
        }
    }

    class VirtualBody
    {
        public Vector3 position;
        public Vector3 velocity;
        public float mass;

        public VirtualBody(CelestialBody body)
        {
            position = body.transform.position;
            velocity = body.CelestialInitialVelocity;
            mass = body.CelestialMass;
        }
    }
}

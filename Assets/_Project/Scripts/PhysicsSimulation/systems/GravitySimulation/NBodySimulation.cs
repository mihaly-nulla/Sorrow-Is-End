using System.Collections.Generic;
using System.Linq;
using UnityEngine;

public class NBodySimulation : MonoBehaviour
{
    List<CelestialBody> CelestialBodies;
    static NBodySimulation Instance;

    private void Awake()
    {
        CelestialBodies = FindObjectsByType<CelestialBody>(FindObjectsSortMode.None).ToList();
        Time.fixedDeltaTime = Universe.physicsTimeStep;
    }

    private void FixedUpdate()
    {
        foreach (var body in CelestialBodies)
        {
            Vector3 acceleration = CalculateAcceleration(body.Position, body);
            body.UpdateVelocity(acceleration, Universe.physicsTimeStep);
        }

        foreach (var body in CelestialBodies)
        {
            body.UpdatePosition(Universe.physicsTimeStep);
        }
    }

    public static Vector3 CalculateAcceleration( Vector3 position, CelestialBody ignoreBody = null)
    {
        Vector3 acceleration = Vector3.zero;
        foreach (var body in Bodies)
        {
            if ( body != ignoreBody)
            {
                float sqrDistance = (body.Position - position).sqrMagnitude;
                Vector3 forceDirection = (body.Position - position).normalized; // Direção da força gravitacional em relação ao corpo atual
                acceleration += forceDirection * Universe.gravitationalConstant * body.CelestialMass / sqrDistance;
            }
        }
        return acceleration;
    }

    public static List<CelestialBody> Bodies
    {
        get
        {
            return SimulationSingleton.CelestialBodies;
        }
    }

    static NBodySimulation SimulationSingleton
    {
        get
        {
            if (Instance == null)
            {
                Instance = FindAnyObjectByType<NBodySimulation>();
            }
            return Instance;
        }
    }
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

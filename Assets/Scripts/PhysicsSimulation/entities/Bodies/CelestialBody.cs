using System.Collections.Generic;
using UnityEngine;

[ExecuteInEditMode]
[RequireComponent(typeof(Rigidbody))]
[RequireComponent(typeof(LineRenderer))]
public class CelestialBody : MonoBehaviour
{
    public enum BodyType { Planet, Moon, Sun }
    public BodyType BodyIdentifier;
    public float CelestialRadius;
    public float CelestialGravity;
    public Vector3 CelestialInitialVelocity;
    public string CelestialBodyName = "Unnamed";

    public Vector3 CelestialVelocity { get; private set; }
    public float CelestialMass { get; private set; }

    Transform MeshHolder;
    Rigidbody RB;

    void Awake()
    {
        InitRigidbody();
        CelestialVelocity = CelestialInitialVelocity;
        RecalculateMass();
    }

    private void InitRigidbody() //
    {
        RB = GetComponent<Rigidbody>(); //
        RB.automaticCenterOfMass = true;
        RB.automaticInertiaTensor = true;
        RB.useGravity = false;
        RB.isKinematic = true;
        RB.interpolation = RigidbodyInterpolation.Interpolate;
        RB.collisionDetectionMode = CollisionDetectionMode.Discrete;
    }

    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }

    public Rigidbody RigidbodyReference
    {
        get
        {
            if (!RB)
            {
                RB = GetComponent<Rigidbody>();
            }
            return RB;
        }
    }

    public Vector3 Position
    {
        get
        {
            return RB.position;
        }
    }

    //A fórmula para gravidade superficial é g = G * M / R^2, onde: M É a massa do corpo celeste, R é o raio do corpo celeste e G é a constante gravitacional.
    //Isolando M, temos M = g * R^2 / G.
    public void RecalculateMass()
    {
        var celestialRadiusFix = CelestialRadius/1000.0f;
        CelestialMass = CelestialGravity * (celestialRadiusFix * celestialRadiusFix) / Universe.gravitationalConstant;
        RigidbodyReference.mass = CelestialMass;
    }

    // A lei da gravitação universal é descrita pela fórmula F = G * (m1 * m2) / r^2
    public void UpdateVelocity(IReadOnlyList<CelestialBody> _allBodies, float timeStep)
    {
        foreach (var body in _allBodies)
        {
            if (body != this)
            {
                float sqrDistance = (body.RB.position - RB.position).sqrMagnitude;
                Vector3 forceDirection = (body.RB.position - RB.position).normalized; // Direção da força gravitacional em rekação ao corpo atual

                Vector3 acceleration = forceDirection * Universe.gravitationalConstant * body.CelestialMass / sqrDistance;
                CelestialVelocity += acceleration * timeStep;
            }
        }
    }

    public void UpdateVelocity(Vector3 acceleration, float timeStep)
    {
        CelestialVelocity += acceleration * timeStep;
    }

    public void UpdatePosition(float timeStep)
    {
        RB.MovePosition(RB.position + CelestialVelocity * timeStep);

    }

    void OnValidate()
    {
        RecalculateMass();
        var celestialRadiusFix = CelestialRadius / 1000.0f;
        CelestialMass = CelestialGravity * (celestialRadiusFix * celestialRadiusFix) / Universe.gravitationalConstant;
        MeshHolder = transform.GetChild(0);
        MeshHolder.localScale = Vector3.one * CelestialRadius * 2.0f;
        gameObject.name = CelestialBodyName;
    }

}

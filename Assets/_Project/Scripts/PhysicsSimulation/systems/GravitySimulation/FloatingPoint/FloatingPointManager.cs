using System.Collections.Generic;
using System.Linq;
using UnityEngine;

public class FloatingPointManager : MonoBehaviour
{
    public float distanceThreshold = 1000;
    public float lerpSpeed = 0.5f;

    List<Transform> physicsObjects;
    SpaceShip shipController;
    Camera playerCamera;

    public event System.Action PostFloatingOriginUpdate;

    private void Awake()
    {
        var ship = FindAnyObjectByType<SpaceShip>();
        var bodies = FindObjectsByType<CelestialBody>(FindObjectsSortMode.None);

        physicsObjects = new List<Transform>();
        physicsObjects.Add(ship.transform);

        foreach (var body in bodies)
        {
            physicsObjects.Add(body.transform);
        }

        playerCamera = Camera.main;
    }

    void LateUpdate()
    {
        UpdateFloatingOrigin();
        if (PostFloatingOriginUpdate != null)
        {
            PostFloatingOriginUpdate();
        }
    }

    void UpdateFloatingOrigin()
    {
        Vector3 originOffset = playerCamera.transform.position;
        float dstFromOrigin = originOffset.magnitude;

        if (dstFromOrigin > distanceThreshold)
        {
            foreach (Transform t in physicsObjects)
            {
                //Vector3 smoothOffset = Vector3.Lerp(Vector3.zero, originOffset, lerpSpeed);
                if (t != null)
                {
                    //t.Translate(originOffset);
                    t.position -= originOffset;
                }
            }
        }
    }
}

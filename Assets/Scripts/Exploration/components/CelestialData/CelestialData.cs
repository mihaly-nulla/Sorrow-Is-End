using NUnit.Framework;
using UnityEngine;
using System.Collections.Generic;

[ExecuteInEditMode]
public class CelestialData : MonoBehaviour
{
    [Header("Configuration")]
    public bool IgnoreScaleFromParent = true;

    [Header("Environment Identificators")]
    public string EnvironmentID = string.Empty;
    public string EnvironmentName = "?";

    [Header("Environment Informations")]
    public string EnvironmentType = string.Empty;
    [TextArea(3, 20)]
    public string EnvironmentDescription = string.Empty;
    [TextArea(3, 20)]
    public string EnvironmentHistoryTheory = string.Empty;
    public List<string> EnvironmentCharacteristics = new List<string>();

    [Header("Environment Complementary Info")]
    private float Gravity; //Recuperada de CelestialBody
    public float Temperature;
    public List<string> PredominantElements = new List<string>();

    [Header("Environment Locations")]
    public List<LocationData> Locations = new List<LocationData>();
    // Start is called once before the first execution of Update after the MonoBehaviour is created

    private void Awake()
    {
        var celestial_body = GetComponentInParent<CelestialBody>();

        if(IgnoreScaleFromParent) transform.localScale = Vector3.one;

        if (celestial_body != null)
        {
            this.Gravity = celestial_body.CelestialGravity;
        }

        var detection_area = GetComponent<SphereCollider>();

        /*if (detection_area != null)
        {
            detection_area.radius = celestial_body.CelestialRadius + (celestial_body.CelestialRadius/2f);
        }*/
    }
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

using UnityEngine;
using System.Collections.Generic;

public class LocationData : MonoBehaviour
{
    [Header("Location Identificators")]
    public string LocationID = string.Empty;
    public string LocationName = "??";

    [Header("Location Informations")]
    public string LocationType = string.Empty;
    public string LocationDescription = string.Empty;
    public List<string> LocationKeyFeatures = new List<string>();
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

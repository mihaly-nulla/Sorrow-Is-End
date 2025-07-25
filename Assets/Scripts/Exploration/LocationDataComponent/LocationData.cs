using UnityEngine;
using System.Collections.Generic;

public class LocationData : MonoBehaviour
{
    [Header("Location Identificators")]
    public string location_id = string.Empty;
    public string location_name = "??";

    [Header("Location Informations")]
    public string location_type = string.Empty;
    public string location_description = string.Empty;
    public List<string> location_key_features = new List<string>();
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

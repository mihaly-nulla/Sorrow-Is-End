using NUnit.Framework;
using UnityEngine;
using System.Collections.Generic;
using System.Linq;

public class LocationDataList : MonoBehaviour
{
    [Header("Major Locations")]
    public List<LocationData> LocationList = new List<LocationData>();
    // Start is called once before the first execution of Update after the MonoBehaviour is created

    private void Awake()
    {
        this.LocationList = GetComponentsInChildren<LocationData>().ToList();
    }
    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

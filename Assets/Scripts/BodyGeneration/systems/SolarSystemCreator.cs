using Genesis;
using Genesis.Factory.Universe.CreationModule.entities.region;
using Newtonsoft.DTO.World;
using Newtonsoft.Serializer;
using NUnit.Framework;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

public class SolarSystemCreator : DatabaseCreator
{
    [Header("Informacoes do Sistema Solar")]
    public string solarSystemName;
    public string solarSystemId;

    private List<CelestialData> CelestialDataList = new List<CelestialData>();

    private Atlas InstanceHolder;

    void Awake()
    {
        base.Awake();

        this.CelestialDataList = FindObjectsByType<CelestialData>(FindObjectsSortMode.None).ToList();

        this.InstanceHolder = Atlas.Instance;

        var environmentFactory = this.InstanceHolder.GetEnvironmentManager();
        foreach (var celestialData in this.CelestialDataList)
        {
            Dictionary<string, Location> relevantLocations = new Dictionary<string, Location>();

            foreach (var locationData in celestialData.Locations)
            {
                relevantLocations.Add(
                                locationData.LocationID,
                                environmentFactory.CreateEnvironmentLocation(
                                    locationData.LocationID,
                                    locationData.LocationName,
                                    locationData.LocationType,
                                    locationData.LocationDescription,
                                    locationData.LocationKeyFeatures
                                )
                );
            }
            // Create a new environment for each CelestialData
            var environment = environmentFactory.CreateEnvironment(
                celestialData.EnvironmentID,
                celestialData.EnvironmentName,
                celestialData.EnvironmentType,
                celestialData.EnvironmentDescription,
                celestialData.EnvironmentCharacteristics,
                celestialData.EnvironmentHistoryTheory,
                relevantLocations
            );
            // Add the created environment to the EnvironmentManager
            environmentFactory.AddEnvironment(environment);
        }

        var solarSystemDTO = new UniverseMapper().ToDTO(environmentFactory.EnvironmentDatabase);

        string serializedSolarSystem = new NewtonsoftSerializer().Serialize(solarSystemDTO);

        base.Save((int)SaveDataType.Environment, this.solarSystemId, serializedSolarSystem);
    }


    void Start()
    {
        
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

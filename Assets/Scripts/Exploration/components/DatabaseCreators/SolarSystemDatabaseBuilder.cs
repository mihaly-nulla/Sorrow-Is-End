using Genesis;
using Genesis.Factory.Universe.CreationModule.entities.region;
using Genesis.Factory.Universe.CreationModule.systems;
using Newtonsoft.DTO.World;
using Newtonsoft.Serializer;
using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

public class SolarSystemDatabaseBuilder : DatabaseCreator
{
    public string systemName;
    public string systemID;

    private List<CelestialData> CelestialDataList;
    private string DatabaseJson;
    private EnvironmentFactory environmentFactory;
    private NewtonsoftSerializer serializer;
    private int SaveData = (int)SaveDataType.Environment;
    private new void Awake()
    {
        base.Awake();

        Atlas.Instance.SetFileStorageSystem(this);

        this.serializer = new NewtonsoftSerializer();

        BuildSolarSystem();
    }

    public void BuildSolarSystem()
    {
        this.CelestialDataList = FindObjectsByType<CelestialData>(FindObjectsSortMode.None).ToList();
        this.environmentFactory = Atlas.Instance.GetEnvironmentManager();

        foreach (var environment in this.CelestialDataList)
        {
            if(environment.EnvironmentID != string.Empty)
            {
                var locationsDictionary = new Dictionary<string, Location>();
                foreach (var location in environment.Locations)
                {
                    locationsDictionary.Add(location.LocationID, environmentFactory.CreateEnvironmentLocation(
                            location.LocationID,
                            location.LocationName,
                            location.LocationType,
                            location.LocationDescription,
                            location.LocationKeyFeatures
                        )
                    );
                }
                var atlasEnvironment = this.environmentFactory.CreateEnvironment(
                    environment.EnvironmentID,
                    environment.EnvironmentName,
                    environment.EnvironmentType,
                    environment.EnvironmentDescription,
                    environment.EnvironmentCharacteristics,
                    environment.EnvironmentHistoryTheory,
                    locationsDictionary
                );
            }

            UniverseMapper universeMapper = new UniverseMapper();

            var environmentDTO = universeMapper.ToDTO(this.environmentFactory.EnvironmentDatabase);

            string json = this.serializer.Serialize(environmentDTO);
            Save(SaveData, systemName, json);
        }
    }
}

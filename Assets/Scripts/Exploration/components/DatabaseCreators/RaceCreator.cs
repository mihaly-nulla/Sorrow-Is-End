using Genesis;
using Genesis.Factory.Universe.CreationModule.entities.race;
using Genesis.Heart.AffectionModule.entities;
using Genesis.Heart.PersonalityModule.entities;
using Newtonsoft.DTO.Characters;
using Newtonsoft.DTO.Characters.Affection;
using Newtonsoft.DTO.Characters.Identity;
using Newtonsoft.DTO.Characters.Personality;
using Newtonsoft.DTO.Races;
using Newtonsoft.Json;
using Newtonsoft.Serializer;
using NUnit.Framework;
using System;
using System.Collections.Generic;
using UnityEngine;

public class RaceCreator : MonoBehaviour
{
    [Header("Race ID")]
    public string RaceID = string.Empty;

    [Header("Race General Descriptions")]
    public string RaceName = string.Empty;
    [TextArea(3, 10)]
    public string RaceAppearenceDesription = string.Empty;
    [TextArea(3, 10)]
    public string RaceLoreDescription = string.Empty;

    [Header("Race Specific Description")]
    public RaceSpecificDescriptionEntry RaceSpecificDescription = new RaceSpecificDescriptionEntry();   

    [System.Serializable]
    public class RaceSpecificDescriptionEntry
    {
        [TextArea(3, 10)]
        public string RacialGeneralOverview = string.Empty;
        [TextArea(3, 10)]
        public string RacialCulturalValues = string.Empty;
        [TextArea(3, 10)]
        public string RacialSocialBehavior = string.Empty;
        [TextArea(3, 10)]
        public string RacialAbilites = string.Empty;
    }
    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        Atlas atlas = Atlas.Instance;

        try
        {
            atlas.GetRaceManager().GetRaceById(RaceID);
        }
        catch (InvalidOperationException)
        {
            atlas.GetRaceManager().CreateRace(
                RaceID,
                RaceName,
                new RaceDescription(
                    RaceSpecificDescription.RacialGeneralOverview,
                    RaceSpecificDescription.RacialCulturalValues,
                    RaceSpecificDescription.RacialSocialBehavior,
                    RaceSpecificDescription.RacialAbilites
                ),
                RaceAppearenceDesription,
                RaceLoreDescription
            );

            UniverseRacesMapper racesMapper = new UniverseRacesMapper();
            var racesDTO = racesMapper.ToDTO(atlas.GetRaceManager().RaceDatabase);

            NewtonsoftSerializer serializer = new NewtonsoftSerializer();
            string json = serializer.Serialize(racesDTO);

            atlas.SaveSystemData((int)SaveDataType.Race, "races", json);

            Race npcRace = atlas.GetRaceManager().GetRaceById("AI");
        }
        /*if (atlas.GetRaceManager().GetRaceById(RaceID) == null)
        {
            atlas.GetRaceManager().CreateRace(
                RaceID,
                RaceName,
                new RaceDescription(
                    RaceSpecificDescription.RacialGeneralOverview,
                    RaceSpecificDescription.RacialCulturalValues,
                    RaceSpecificDescription.RacialSocialBehavior,
                    RaceSpecificDescription.RacialAbilites
                ),
                RaceAppearenceDesription,
                RaceLoreDescription
            );

            UniverseRacesMapper racesMapper = new UniverseRacesMapper();
            var racesDTO = racesMapper.ToDTO(atlas.GetRaceManager().RaceDatabase);

            NewtonsoftSerializer serializer = new NewtonsoftSerializer();
            string json = serializer.Serialize(racesDTO);

            atlas.SaveSystemData((int)SaveDataType.Race,"races", json);
        }*/
    }

    // Update is called once per frame
    void Update()
    {

    }
}

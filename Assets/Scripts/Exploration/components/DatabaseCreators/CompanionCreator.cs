using Genesis;
using Genesis.Heart.AffectionModule.entities;
using Genesis.Heart.PersonalityModule.entities;
using Newtonsoft.DTO.Characters;
using Newtonsoft.DTO.Characters.Affection;
using Newtonsoft.DTO.Characters.Identity;
using Newtonsoft.DTO.Characters.Personality;
using Newtonsoft.Json;
using Newtonsoft.Serializer;
using NUnit.Framework;
using System.Collections.Generic;
using UnityEngine;

public class CompanionCreator : MonoBehaviour
{
    [Header("Character ID")]
    public string CompanionID = string.Empty;

    [Header("Character Identity Data")]
    public CompanionIdentityEntry Identity = new CompanionIdentityEntry();

    [Header("Character Personality Data")]  
    [Header("OCEAN Personality Traits (0-100)")]
    public OCEANEntry OceanTraits = new OCEANEntry();
    [Header("SCHWARTZ Personality Traits (0-100)")]
    public SCHWARTZEntry SchwartzTraits = new SCHWARTZEntry();
    [Header("Dialogue Style")]
    public CompanionDialogueStyleEntry DialogueStyle = new CompanionDialogueStyleEntry(); 

    [Header("NPC Affection Data")]
    public List<CompanionRelationshipEntry> Relationships = new List<CompanionRelationshipEntry>();
    public CompanionSocialStandingEntry SocialStanding = new CompanionSocialStandingEntry();

    [Header("Character Game Context")]
    public List<string> CharacterGameContextList = new List<string>();
    [Header("Character Game Context Samples")]
    [TextArea(3, 10)]
    public string CharacterGameContextSample = string.Empty;

    [System.Serializable]
    public class CompanionIdentityEntry
    {
        public string CompanionName = "?";
        public string RaceID = string.Empty;
        public string CompanionOriginEnvironmentID = string.Empty;
        public string CompanionGender = string.Empty;
        public int CompanionAge = 0;

        [TextArea(3, 10)] // Min 3 lines, Max 10 lines
        public string CompanionBiography = string.Empty;
        [TextArea(3, 10)] // Min 3 lines, Max 10 lines
        public string CompanionRole = string.Empty;
        [TextArea(3, 10)] // Min 3 lines, Max 10 lines
        public string CompanionPhysicalDescription = string.Empty;
        public List<string> CompanionCoreBeliefs = new List<string>();
        public List<string> CompanionLikes = new List<string>();
        public List<string> CompanionDislikes = new List<string>();
    }
    [System.Serializable]
    public class OCEANEntry
    {
        public int Openness = 0;
        public int Conscientiousness = 0;
        public int Extraversion = 0;
        public int Agreeableness = 0;
        public int Neuroticism = 0;
    }

    [System.Serializable]
    public class SCHWARTZEntry
    {
        public int SelfDirection = 0;
        public int Stimulation = 0;
        public int Hedonism = 0;
        public int Achievement = 0;
        public int Power = 0;
        public int Security = 0;
        public int Conformity = 0;
        public int Tradition = 0;
        public int Benevolence = 0;
        public int Universalism = 0;
    }

    [System.Serializable]
    public class CompanionDialogueStyleEntry 
    {
        public string Tone = string.Empty;
        public int Formality = 0;
        public string Vocabulary = string.Empty;
        [TextArea(3, 10)]
        public string VocabularyReference = string.Empty;
    }

    [System.Serializable]
    public class  CompanionRelationshipEntry
    {
        public string TargetNpcId = string.Empty;
        public int AffectionScore = 0;
        public int TrustScore = 0;
        public string FriendshipLevel = string.Empty;
        public List<string> Traits = new List<string>();
    }

    [System.Serializable]
    public class CompanionSocialStandingEntry
    {
        public int ReputationScore = 0;
        public List<string> KnownByNPCs = new List<string>();
        public List<string> UnfavorableNPCs = new List<string>();
    }

    private List<Relationship> ConverteRelationshipEntries()
    {
        List<Relationship> relationships = new List<Relationship>();
        foreach (var entry in Relationships)
        {
            var relationship = new Relationship(
                entry.TargetNpcId,
                entry.AffectionScore,
                entry.TrustScore,
                entry.FriendshipLevel,
                entry.Traits
            );
            relationships.Add(relationship);
        }
        return relationships;
    }

    public void CreateCharacter()
    {
        Atlas atlas = Atlas.Instance;
        atlas.SelectLLMProvider(LLMTypes.OLLAMA, "ATLAS:8b");

        if (atlas.GetCharacterManager().GetNPCBrain(CompanionID) == null)
        {
            var createdCharacter = atlas.GetCharacterManager().CreateNPC(CompanionID);

            //Configure Identity Data
            createdCharacter.NpcIdentity.NpcName = Identity.CompanionName;
            createdCharacter.NpcIdentity.RaceID = Identity.RaceID;
            createdCharacter.NpcIdentity.EnvironmentID = Identity.CompanionOriginEnvironmentID;
            createdCharacter.NpcIdentity.Gender = Identity.CompanionGender;
            createdCharacter.NpcIdentity.Age = Identity.CompanionAge;
            createdCharacter.NpcIdentity.BiographyFull = Identity.CompanionBiography;
            createdCharacter.NpcIdentity.Role = Identity.CompanionRole;
            createdCharacter.NpcIdentity.PhysicalDescription = Identity.CompanionPhysicalDescription;
            createdCharacter.NpcIdentity.CoreBeliefs = Identity.CompanionCoreBeliefs;

            //Configure Personality Data
            createdCharacter.NpcPersonality.oceanPersonality = new OCEAN(
                OceanTraits.Openness,
                OceanTraits.Conscientiousness,
                OceanTraits.Extraversion,
                OceanTraits.Agreeableness,
                OceanTraits.Neuroticism
            );
            createdCharacter.NpcPersonality.schwartzPersonality = new SCHWARTZ(
                SchwartzTraits.SelfDirection,
                SchwartzTraits.Stimulation,
                SchwartzTraits.Hedonism,
                SchwartzTraits.Achievement,
                SchwartzTraits.Power,
                SchwartzTraits.Security,
                SchwartzTraits.Conformity,
                SchwartzTraits.Tradition,
                SchwartzTraits.Benevolence,
                SchwartzTraits.Universalism
            );
            createdCharacter.NpcPersonality.personalityStyle = new DialogueStyle(
                DialogueStyle.Tone,
                DialogueStyle.Formality,
                DialogueStyle.Vocabulary,
                DialogueStyle.VocabularyReference
            );

            //Configure Affection Data
            createdCharacter.NpcAffections.Relationships = ConverteRelationshipEntries();
            createdCharacter.NpcAffections.SocialPerception = new SocialStanding(
                SocialStanding.ReputationScore,
                SocialStanding.KnownByNPCs,
                SocialStanding.UnfavorableNPCs
            );

            //Salvando o npc na base de dados

            var npcDTO = new NPC
            {
                NPCId = createdCharacter.GetNPCID(),
                NpcIdentity = new IdentityMapper().ToDTO(createdCharacter.NpcIdentity),
                NpcPersonality = new PersonalityMapper().ToDTO(createdCharacter.NpcPersonality),
                NpcAffections = new AffectionMapper().ToDTO(createdCharacter.NpcAffections)
            };

            NewtonsoftSerializer serializer = new NewtonsoftSerializer();
            string npcJson = serializer.Serialize(npcDTO);
            atlas.SaveSystemData((int)SaveDataType.Character, createdCharacter.GetNPCID(), npcJson);

            var npcDatabase = atlas.GetCharacterManager().GetAllNPCBrains();

            foreach (var npc in npcDatabase)
            {
                Debug.Log($"NPC ID: {npc.GetNPCID()}, Name: {npc.NpcIdentity.NpcName}");
            }

        }
    }

    // Start is called once before the first execution of Update after the MonoBehaviour is created
    void Start()
    {
        CreateCharacter();
    }

    // Update is called once per frame
    void Update()
    {
        
    }
}

using Genesis;
using Genesis.Heart.AffectionModule.entities;
using Genesis.Heart.PersonalityModule.entities;
using Newtonsoft.DTO.Characters;
using Newtonsoft.DTO.Characters.Affection;
using Newtonsoft.DTO.Characters.Identity;
using Newtonsoft.DTO.Characters.Personality;
using Newtonsoft.DTO.World._Environment;
using Newtonsoft.Serializer;
using NUnit.Framework;
using System.Collections.Generic;
using System.Text;
using System.Threading.Tasks;
using UnityEngine;

public static class DialogueBuilder
{

    private static string BuildPrompt(string environmentJson, string sampleDialogue)
    {
        StringBuilder prompt = new StringBuilder();
        prompt.AppendLine($"Gere, a partir das informações do JSON que representa uma localização de um sistema solar.");
        prompt.AppendLine($"Você deve falar sobre o lugar.");
        prompt.AppendLine("- Dados da localidade (JSON) -");
        prompt.AppendLine("```json");
        prompt.AppendLine(environmentJson);
        prompt.AppendLine("```");
        return prompt.ToString();
    }
    public static async Task<List<string>> BuildNPCResponse(string environmentId, string npcId, string sampleDialogue)
    {
        Atlas atlas = Atlas.Instance;

        NewtonsoftSerializer newtonsoftSerializer = new NewtonsoftSerializer();

        atlas.SetDataSerializer(newtonsoftSerializer);

        if (atlas.GetCharacterManager().GetNPCBrain(npcId) == null)
        {
            var test_npc = atlas.GetCharacterManager().CreateNPC("test");

            test_npc.NpcPersonality.oceanPersonality = new OCEAN(100, 100, 100, 100, 100);

            test_npc.NpcPersonality.schwartzPersonality = new SCHWARTZ(100, 100, 100, 100, 100, 100, 100, 100, 100, 100);

            test_npc.NpcPersonality.personalityStyle = new DialogueStyle(
                "enthusiastic and inspiring",
                30,
                "accessible, full of analogies and metaphors",
                ""
            );

            test_npc.NpcIdentity.NpcName = "Test";
            test_npc.NpcIdentity.RaceID = "human";
            test_npc.NpcIdentity.EnvironmentID = "rua_acasia";
            test_npc.NpcIdentity.Gender = "Male";
            test_npc.NpcIdentity.Age = 30;
            test_npc.NpcIdentity.BiographyFull = "This is a test NPC created to demonstrate the functionality of the Atlas system. It serves as a placeholder for testing purposes.";
            test_npc.NpcIdentity.Role = "Test Role";
            test_npc.NpcIdentity.PhysicalDescription = "A generic test NPC with no specific features.";
            test_npc.NpcIdentity.CoreBeliefs = new List<string>
            {
                "Knowledge is power.",
                "Curiosity drives innovation.",
                "Empathy is essential for understanding others."
            };
            test_npc.NpcIdentity.Likes = new List<string>
            {
                "Reading books",
                "Exploring new ideas",
                "Helping others"
            };

            test_npc.NpcIdentity.Dislikes = new List<string>
            {
                "Ignorance",
                "Close-mindedness",
                "Dishonesty"
            };

            test_npc.NpcAffections.AddRelationship(
                new Relationship(
                    "lucio",
                    80,
                    70,
                    "Friend",
                    new List<string> { "sarcastic", "blunt" }
                )
            );

            test_npc.NpcAffections.SocialPerception = new SocialStanding(
                90,
                new List<string> { "lucio" },
                new List<string> { "dracula" }
            );

            var npcDTO = new NPC
            {
                NPCId = test_npc.GetNPCID(),
                NpcIdentity = new IdentityMapper().ToDTO(test_npc.NpcIdentity),
                NpcPersonality = new PersonalityMapper().ToDTO(test_npc.NpcPersonality),
                NpcAffections = new AffectionMapper().ToDTO(test_npc.NpcAffections)
            };

            string npcJson = new NewtonsoftSerializer().Serialize(npcDTO);

            atlas.SaveSystemData(0, test_npc.NPCId, npcJson);

            Debug.Log("NPC de teste criado.");
        }

        var curEnvironment = atlas.GetEnvironmentManager().GetEnvironmentById(environmentId);

        //Representação Serializável do environment
        EnvironmentMapper environmentMapper = new EnvironmentMapper();
        var environmentDTO = environmentMapper.ToDTO(curEnvironment);

        NewtonsoftSerializer serializer = new NewtonsoftSerializer();
        string prompt = BuildPrompt(serializer.Serialize(environmentDTO), sampleDialogue);

        Debug.Log($"Prompt que será enviado para IA:{prompt}");
        Debug.Log($"Carregando personagem NPC ID: {npcId}");
        string loadedCharacter = atlas.LoadSystemData(0, npcId);
        Debug.Log($"Personagem carregado: {loadedCharacter}");

        string response = "";
        try
        {
            // A linha onde a execução está parando
            response = await atlas.CommunicateWithCharacter("test", prompt, "AIzaSyCNj8tgO5AqHIGT2uTw9dMvLG2Wl_4DyM8");
        }
        catch (System.Exception ex)
        {
            // Se uma exceção for capturada, ela será exibida
            // no console do Unity e a execução continuará.
            Debug.LogError($"Erro na comunicação com a IA: {ex.Message}");
            Debug.Log("Execução do BuildNPCResponse interrompida.");
            return new List<string> { "Desculpe, não consigo responder agora." };
        }

        List<string> responses = MultilineSplit.GetParagraphs(response);

        foreach (var res in responses)
        {
            Debug.Log($"Resposta da IA: {res}");
        }

        return responses;

    }
}

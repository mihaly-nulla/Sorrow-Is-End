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
using Unity.VisualScripting;
using UnityEngine;
using System.Text.RegularExpressions;
public static class DialogueBuilder
{
    private static string BuildIntroductionToUser(string companionContext)
    {
        StringBuilder prompt = new StringBuilder();
        prompt.AppendLine("=== SITUAÇÃO ATUAL DA CENA (MÁXIMA PRIORIDADE) ===");
        prompt.AppendLine("A nave Condor acabou de entrar na órbita de um corpo celeste completamente INEXPLORADO.");
        prompt.AppendLine("Este corpo celeste é um mistério total neste momento. Seus sensores empáticos não conseguem ler nada ainda.");
        prompt.AppendLine("Sua ÚNICA tarefa agora é gerar um diálogo introdutório chamando o 'Vagalume' para fazer a primeira descrição visual/emocional do planeta.");

        prompt.AppendLine("\n=== RESTRIÇÕES CRÍTICAS PARA ESTE DIÁLOGO ===");
        prompt.AppendLine("1. NÃO INVENTE DADOS: Você está olhando para o corpo celeste pela primeira vez. É proibido inventar luas, atmosferas, anéis ou emoções para ele agora.");
        prompt.AppendLine("2. NÃO LEIA DIÁRIOS AINDA: Você sabe que o Viajante misterioso visitou este lugar, mas os dados estão inacessíveis. Você DESCONHECE qual emoção ele sentiu ali. Não invente ou cite nenhum trecho de diário neste turno.");
        prompt.AppendLine("3. INICIE A CONVERSA: Faça uma pergunta instigante, em personagem (como CHICA, a IA amiga e preocupada com o combustível crítico), pedindo para o Vagalume descrever o que ele sente ao olhar pela janela da cabine.");
        //prompt.AppendLine("Você e o jogador acabaram de entrar na órbita de um corpo celeste ainda inexplorado.");
        //prompt.AppendLine("Gere um diálogo introdutório para que o jogador faça a descrição do corpo celeste para você, dado o seu contexto \"CONTEXTO E REGRAS\".");
        //prompt.AppendLine("O objetivo é, a partir da descrição emocional do jogador, cruzar com dados antigos aos quais você possui acesso na base de dados dos \"Vagalumes\", para descobrir qual corpo celeste vocês estão observando.");
        //prompt.AppendLine("Você desconhece qual emoção o Viajante anterior sentiu, e apenas sabe que ele visitou esse corpo celeste.");
        //prompt.AppendLine("Você deve respeitar TODAS as suas definições de personagem, personalidade, contexto, relações e vocabulários.");
        prompt.AppendLine($"- CONTEXTO E REGRAS -");
        prompt.AppendLine(companionContext);
        return prompt.ToString();
    }

    private static string BuildDescriptionPrompt(string environmentJson, string companionContext, string emotion)
    {
        StringBuilder prompt = new StringBuilder();
        prompt.AppendLine("Você inferiu que estão na órbita do corpo celeste em questão e deve iniciar sua fala com frases que evidenciem isso.");
        prompt.AppendLine("A partir das informações do JSON que representa a localização atualmente observada, gere uma resposta que a descreva.");
        prompt.AppendLine("Faça uma análise profunda do ambiente, destacando suas características únicas e qualquer elemento notável.");
        prompt.AppendLine("A partir da sua análise e dos dados relatados pelo viajante anterior, faça comparações com base na emoção sentida pelo jogador. Você deve, por exemplo, avaliar como uma atmosfera escura pode estar associada a uma certa emoção. ");
        prompt.AppendLine("Você deve respeitar TODAS as suas definições de personagem, personalidade, contexto, relações e vocabulários.");
        prompt.AppendLine($"- DADOS DA LOCALIDADE -");
        prompt.AppendLine("```json");
        prompt.AppendLine(environmentJson);
        prompt.AppendLine("```");
        prompt.AppendLine($"- EMOÇÃO ATUAL DO JOGADOR -");

        switch(emotion)
        {
            case "A":
                prompt.AppendLine("Apatia");
                break;
            case "C":
                prompt.AppendLine("Calma");
                break;
            case "E":
                prompt.AppendLine("Esperança");
                break;
            case "F":
                prompt.AppendLine("Felicidade");
                break;
            case "T":
                prompt.AppendLine("Tristeza");
                break;
        }

        prompt.AppendLine($"- CONTEXTO E REGRAS  -");
        prompt.AppendLine(companionContext);

        Debug.Log($"Prompt construído:{prompt.ToString()}");
        return prompt.ToString();
    }

    private static string CheckPlayerEmotion(string userInput)
    {
        StringBuilder prompt = new StringBuilder();
        prompt.AppendLine("Faça uma análise da emoção predominante do input do jogador, dentre Apatia, Calma, Esperança, Felicidade e Tristeza.");
        prompt.AppendLine("Responda apenas com a letra correspondente à emoção: A para Apatia, C para Calma, E para Esperança, F para Felicidade e T para Tristeza.");
        prompt.AppendLine("Em hipótese alguma adicione algo além da letra na resposta.");
        prompt.AppendLine($"- DESCRIÇÃO FEITA PELO JOGADOR -");
        prompt.AppendLine(userInput);

        return prompt.ToString();
    }

    public static string BuildCompanionContext(CompanionCreator companionCreator)
    {
        StringBuilder contextBuilder = new StringBuilder();
        contextBuilder.AppendLine("A seguir são apresentados contextos e regras que você deve respeitar para se adequar ao cenário do jogo:");
        foreach (var context in companionCreator.CharacterGameContextList)
        {
            contextBuilder.AppendLine(context);
        }

        return contextBuilder.ToString();
    }

    public static async Task<string> BuildNPCResponse(string environmentId, string npcId, CompanionCreator companionCreator, string userInput, string emotion)
    {
        Atlas atlas = Atlas.Instance;

        bool isTaskFlag = false;

        NewtonsoftSerializer newtonsoftSerializer = new NewtonsoftSerializer();

        atlas.SetDataSerializer(newtonsoftSerializer);

        if(atlas.GetCharacterManager().GetNPCBrain(npcId) == null)
        {
            companionCreator.CreateCharacter();
        }

        string prompt;

        if (userInput == string.Empty)
        {
            string characterContext = BuildCompanionContext(companionCreator);
            prompt = BuildIntroductionToUser(characterContext);
        }

        else if (emotion == "A" || emotion == "C" || emotion == "E" || emotion == "F" || emotion == "T")
        {
            var curEnvironment = atlas.GetEnvironmentManager().GetEnvironmentById(environmentId);

            EnvironmentMapper environmentMapper = new EnvironmentMapper();
            var environmentDTO = environmentMapper.ToDTO(curEnvironment);

            NewtonsoftSerializer serializer = new NewtonsoftSerializer();

            string characterContext = BuildCompanionContext(companionCreator);
            prompt = BuildDescriptionPrompt(serializer.Serialize(environmentDTO), characterContext, emotion);
        } else
        {
            isTaskFlag = true;
            prompt = CheckPlayerEmotion(userInput);
        }

        Debug.Log($"Prompt que será enviado para IA:{prompt}");
        Debug.Log($"Carregando personagem NPC ID: {npcId}");
        string loadedCharacter = atlas.LoadSystemData((int)SaveDataType.Character, npcId);
        Debug.Log($"Personagem carregado: {loadedCharacter}");

        string response = string.Empty;
        try
        {
            for (int i = 0; i < 3; i++)
            {
                if (!string.IsNullOrWhiteSpace(response)) break;
                Debug.Log($"Tentativa {i + 1} de comunicação com a IA...");

                if (!isTaskFlag)
                {
                    Debug.Log("MODO CHARACTER");
                    response = await atlas.CommunicateWithCharacter(npcId, prompt, GameOptions.Instance.APIKey);
                }
                else
                {
                    Debug.Log("MODO AGENT");
                    response = await atlas.CommunicateWithAgent(npcId, prompt, GameOptions.Instance.APIKey);
                }
            }
        }
        catch (System.Exception ex)
        {
            // Se uma exceção for capturada, ela será exibida
            // no console do Unity e a execução continuará.
            Debug.LogError($"Erro na comunicação com a IA: {ex.Message}");
            Debug.Log("Execução do BuildNPCResponse interrompida.");
            return "Desculpe, não consigo responder agora.";
        }

        return response;
    }

    /*public static async Task<List<string>> BuildNPCResponseFromSample(string environmentId, string npcId, string sampleDialogue)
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

    }*/
}

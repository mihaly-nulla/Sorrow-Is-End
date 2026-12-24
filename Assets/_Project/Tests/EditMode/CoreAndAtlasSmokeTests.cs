using System;
using NUnit.Framework;
using Newtonsoft.Communication;
using Newtonsoft.Serializer;

namespace SorrowIsEnd.Tests.EditMode
{
    [TestFixture]
    public class CoreAndAtlasSmokeTests
    {
        private class SampleDto
        {
            public string Name { get; set; }
            public int Value { get; set; }
        }

        [Test]
        public void Universe_Constants_ArePositive()
        {
            Assert.Greater(Universe.gravitationalConstant, 0f);
            Assert.Greater(Universe.physicsTimeStep, 0f);
        }

        [Test]
        public void NewtonsoftSerializer_RoundTrip_PreservesFields()
        {
            var serializer = new NewtonsoftSerializer();
            var original = new SampleDto { Name = "Bryndor", Value = 42 };

            string json = serializer.Serialize(original);
            var restored = serializer.Deserialize<SampleDto>(json);

            Assert.IsNotNull(restored);
            Assert.AreEqual("Bryndor", restored.Name);
            Assert.AreEqual(42, restored.Value);
        }

        [Test]
        public void NewtonsoftSerializer_DeserializeEmpty_ReturnsNull()
        {
            var serializer = new NewtonsoftSerializer();

            var result = serializer.Deserialize<SampleDto>(string.Empty);

            Assert.IsNull(result);
        }

        [Test]
        public void Retriever_ParseGEMINI_ValidPayload_ExtractsText()
        {
            const string payload = "{\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"Orbit confirmed.\"}]}}]}";

            string result = Retriever.ParseGEMINI(payload);

            Assert.AreEqual("Orbit confirmed.", result);
        }

        [Test]
        public void Retriever_ParseGEMINI_EmptyCandidates_ReturnsFallbackErrorString()
        {
            const string payload = "{\"candidates\":[]}";

            string result = Retriever.ParseGEMINI(payload);

            Assert.IsTrue(result.StartsWith("Erro:", StringComparison.Ordinal));
        }

        [Test]
        public void Retriever_ParseGEMINI_MalformedJson_ThrowsException()
        {
            Assert.Catch<Exception>(() => Retriever.ParseGEMINI("{invalid json"));
        }
    }
}

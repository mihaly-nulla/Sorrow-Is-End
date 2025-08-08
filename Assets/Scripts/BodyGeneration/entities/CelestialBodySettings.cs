using UnityEngine;

[CreateAssetMenu(menuName = "Celestial Body/Celestial Object")]
public class CelestialBodySettings : ScriptableObject
{
    public CelestialShapeData shape;
    public CelestialShadingData shading;
}
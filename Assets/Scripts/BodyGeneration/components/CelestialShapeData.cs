using System.Collections;
using System.Collections.Generic;
using UnityEngine;

public abstract class CelestialShapeData : ScriptableObject
{
    public bool randomize;
    public int seed;

    public ComputeShader heightMapCompute;
}

using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

public static class OrbitEvents
{
    public static Action<CelestialData> OnPlayerEnterOrbit;
    public static Action<CelestialData> OnPlayerExitOrbit;
}

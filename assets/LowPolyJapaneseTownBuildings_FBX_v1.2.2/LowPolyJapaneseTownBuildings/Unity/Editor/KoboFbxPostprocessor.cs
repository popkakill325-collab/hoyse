// Kobo Assets - Unity import helper (Editor only).
// Put this file anywhere under an "Editor" folder in your Unity project, then import (or reimport) the Kobo FBX files.
// What it does, only for Kobo assets (materials named palette32*/Kobo_*/car_glass, nodes named UCX_*):
//  - UCX_* collision meshes become convex MeshColliders (their visible mesh is removed).
//  - "*_Emissive" / "Kobo_Emissive" materials glow with the palette texture; "palette32_WindowGlow" gets the
//    same emission map but starts at 0 (raise _EmissionColor for night scenes).
//  - Glass and blob-shadow materials become transparent; blob shadows do not cast shadows.
//  - Character faces (palette32_face) get their textures/face_*.png with alpha clip for the painted eyes.
//  - Character clips are renamed to Idle / Walk / Run ... and the looping ones are set to loop.
// Works with URP (Lit) and the Built-in pipeline (Standard). Tested with Unity 6.6 (6000.6).
#if UNITY_EDITOR
using System.Collections.Generic;
using System.IO;
using System.Text.RegularExpressions;
using UnityEditor;
using UnityEditor.AssetImporters;
using UnityEngine;
using UnityEngine.Rendering;

// Every Kobo pack ships its own copy under a pack-specific class name (Unity rejects two postprocessors with the
// same name). When several packs are in one project, only the newest copy (highest HelperVersion) does the work.
public class KoboFbxPostprocessor_LowPolyJapaneseTownBuildings : AssetPostprocessor
{
    public const int HelperVersion = 3;
    static bool? s_Leader;
    static bool IsLeader
    {
        get
        {
            if (s_Leader.HasValue) return s_Leader.Value;
            var mine = System.Reflection.MethodBase.GetCurrentMethod().DeclaringType;
            System.Type best = null; int bestVer = -1;
            foreach (var t in TypeCache.GetTypesDerivedFrom<AssetPostprocessor>())
            {
                if (!t.Name.StartsWith("KoboFbxPostprocessor")) continue;
                var f = t.GetField("HelperVersion", System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.Static);
                int v = f != null ? (int)f.GetRawConstantValue() : 0;
                if (best == null || v > bestVer || (v == bestVer && string.CompareOrdinal(t.FullName, best.FullName) < 0)) { best = t; bestVer = v; }
            }
            s_Leader = best == mine;
            return s_Leader.Value;
        }
    }

    static readonly HashSet<string> LoopClips = new HashSet<string> {
        "Idle", "Walk", "Run", "Walk_Back", "Jump_Air", "Talk", "Sit", "Fly", "Swim", "Drive" };

    // Character -> face texture (textures/<name>.png next to the models folder).
    static readonly Dictionary<string, string> FaceTextures = new Dictionary<string, string> {
        { "npc_clerk_01", "face_eye_clerk" }, { "npc_grandma_01", "face_eye_grandma" },
        { "npc_salaryman_01", "face_eye_male" }, { "npc_schoolboy_01", "face_eye_boy" },
        { "npc_schoolgirl_01", "face_eye_brown2_c" }, { "npc_station_01", "face_eye_male" } };

    public override int GetPostprocessOrder() { return 100; } // after the render pipeline's own material setup

    static string BaseName(string matName) { return Regex.Replace(matName ?? "", @"\.\d{3}$", ""); }

    static bool IsKoboMaterial(string n)
    {
        return n.StartsWith("palette32") || n.StartsWith("Kobo_") || n == "car_glass" || n == "Poster_Paper"
            || n.StartsWith("palette_") || n.EndsWith("_Emissive") || n.EndsWith("_WindowGlow");
    }

    // Palette atlases hold tiny colour cells: mipmaps and block compression would blend neighbouring colours
    // (models turn grey / characters dark when seen from a distance).
    void OnPreprocessTexture()
    {
        if (!IsLeader) return;
        string f = Path.GetFileNameWithoutExtension(assetPath);
        bool palette = f.Contains("palette") || f.StartsWith("face_eye");
        if (!palette) return;
        var ti = (TextureImporter)assetImporter;
        ti.mipmapEnabled = false;
        ti.textureCompression = TextureImporterCompression.Uncompressed;
        ti.filterMode = FilterMode.Bilinear;
        ti.wrapMode = TextureWrapMode.Clamp;
        ti.alphaIsTransparency = f.StartsWith("face_eye");
    }

    void OnPreprocessAnimation()
    {
        if (!IsLeader) return;
        var mi = assetImporter as ModelImporter;
        if (mi == null || !assetPath.ToLowerInvariant().EndsWith(".fbx")) return;
        var clips = mi.defaultClipAnimations;
        if (clips == null || clips.Length == 0) return;
        bool kobo = false;
        foreach (var c in clips) if (c.takeName.Contains("_rig|")) kobo = true;
        if (!kobo || (mi.clipAnimations != null && mi.clipAnimations.Length > 0)) return; // keep user edits
        foreach (var c in clips)
        {
            string shortName = c.takeName.Substring(c.takeName.LastIndexOf('|') + 1);
            c.name = shortName;
            c.loopTime = LoopClips.Contains(shortName);
        }
        mi.clipAnimations = clips;
    }

    void OnPreprocessMaterialDescription(MaterialDescription description, Material material, AnimationClip[] clips)
    {
        if (!IsLeader) return;
        string n = BaseName(description.materialName);
        if (!IsKoboMaterial(n)) return;
        bool urp = material.HasProperty("_BaseMap");

        Texture tex = null;
        string wanted = null; // texture file name (no extension) the FBX asks for
        TexturePropertyDescription td;
        if (description.TryGetProperty("DiffuseColor", out td))
        {
            if (td.texture != null) tex = td.texture;
            else if (!string.IsNullOrEmpty(td.path))
                wanted = Regex.Replace(Path.GetFileNameWithoutExtension(td.path.Replace('\\', '/')), @"_\d{3}$", "");
        }
        if (tex == null && wanted == null)
        {
            string face;
            if (n == "palette32_face" && FaceTextures.TryGetValue(Path.GetFileNameWithoutExtension(assetPath), out face)) wanted = face;
            else if (n == "Kobo_Shadow") wanted = "shadow_blob";
            else if (n == "Poster_Paper") wanted = "poster_paper_blank";
            else wanted = "palette32_tone";
        }
        if (tex == null) tex = FindPackTexture(wanted);
        if (tex == null && n != "palette32_face") NeedsExtract.Add(assetPath); // unpack the FBX's embedded copy once

        if (tex != null)
        {
            if (urp) material.SetTexture("_BaseMap", tex);
            if (material.HasProperty("_MainTex")) material.SetTexture("_MainTex", tex);
            if (urp) material.SetColor("_BaseColor", Color.white);
            if (material.HasProperty("_Color")) material.SetColor("_Color", Color.white);
        }
        // Flat low-poly look: no metal, soft highlights.
        if (material.HasProperty("_Metallic")) material.SetFloat("_Metallic", 0f);
        if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", 0.15f);
        if (material.HasProperty("_Glossiness")) material.SetFloat("_Glossiness", 0.15f);

        if (n == "palette32_face")
        {
            material.SetFloat("_AlphaClip", 1f);
            material.SetFloat("_Cutoff", 0.5f);
            material.EnableKeyword("_ALPHATEST_ON");
            material.SetOverrideTag("RenderType", "TransparentCutout");
            material.renderQueue = (int)RenderQueue.AlphaTest;
            if (!urp) { material.SetFloat("_Mode", 1f); }
        }
        else if (n.EndsWith("_Emissive") || n.EndsWith("_WindowGlow"))
        {
            material.EnableKeyword("_EMISSION");
            material.globalIlluminationFlags = MaterialGlobalIlluminationFlags.RealtimeEmissive;
            if (tex != null) material.SetTexture("_EmissionMap", tex);
            material.SetColor("_EmissionColor", n.EndsWith("_WindowGlow") ? Color.black : Color.white);
        }
        else if (n == "Kobo_Glass" || n == "car_glass" || n == "Kobo_Shadow")
        {
            MakeTransparent(material, urp);
            if (n != "Kobo_Shadow")
            {
                var c = urp ? material.GetColor("_BaseColor") : material.GetColor("_Color");
                if (c.a > 0.95f) c.a = 0.45f;
                if (urp) material.SetColor("_BaseColor", c); else material.SetColor("_Color", c);
                if (material.HasProperty("_Smoothness")) material.SetFloat("_Smoothness", 0.8f);
            }
        }
    }

    static readonly HashSet<string> NeedsExtract = new HashSet<string>();

    static void OnPostprocessAllAssets(string[] imported, string[] deleted, string[] moved, string[] movedFrom)
    {
        if (NeedsExtract.Count == 0 || !IsLeader) return;
        var list = new List<string>(NeedsExtract);
        NeedsExtract.Clear();
        var retry = new List<string>();
        foreach (var p in list)
        {
            var mi = AssetImporter.GetAtPath(p) as ModelImporter;
            if (mi == null) continue;
            if (!mi.userData.Contains("kobo_textures_extracted"))
            {
                string dir = Path.GetDirectoryName(p).Replace('\\', '/') + "/Textures";
                Directory.CreateDirectory(dir);
                mi.ExtractTextures(dir);
                mi.userData = (mi.userData + " kobo_textures_extracted").Trim();
                AssetDatabase.WriteImportSettingsIfDirty(p);
                AssetDatabase.ImportAsset(dir, ImportAssetOptions.ImportRecursive | ImportAssetOptions.ForceSynchronousImport);
            }
            if (Retried.Add(p)) retry.Add(p); // a sibling may have unpacked the shared palette meanwhile
        }
        foreach (var p in retry) AssetDatabase.ImportAsset(p, ImportAssetOptions.ForceUpdate);
    }

    static readonly HashSet<string> Retried = new HashSet<string>();

    // Kobo packs keep their textures in palette/ or textures/ beside models/ (FBX embeds a copy that Unity does not unpack).
    Texture FindPackTexture(string name)
    {
        if (string.IsNullOrEmpty(name)) return null;
        string dir = Path.GetDirectoryName(assetPath).Replace('\\', '/');
        string model = Path.GetFileNameWithoutExtension(assetPath);
        string[] folders = { dir, dir + "/Textures", dir + "/palette", dir + "/textures", dir + "/../palette", dir + "/../textures", dir + "/../../palette", dir + "/../../textures" };
        foreach (var f in folders)
        {
            // "<model>_<texture>.png" first: a pack that mixes models from several packs (the free sampler) ships
            // per-model copies when two models use different palettes under the same file name.
            var cands = name.StartsWith("palette") ? new[] { model + "_" + name, name, "palette32_tone_v2", "palette32_tone" } : new[] { model + "_" + name, name };
            foreach (var cand in cands)
            {
                string full = Path.GetFullPath(f + "/" + cand + ".png").Replace('\\', '/');
                int i = full.LastIndexOf("/Assets/");
                if (i < 0) continue;
                string ap = full.Substring(i + 1);
                if (!File.Exists(full)) continue;
                context.DependsOnArtifact(ap);
                var t = AssetDatabase.LoadAssetAtPath<Texture2D>(ap);
                if (t != null) return t;
            }
        }
        // Last resort: same file name anywhere in the pack folder.
        string packRoot = Path.GetDirectoryName(dir).Replace('\\', '/');
        if (AssetDatabase.IsValidFolder(packRoot))
            foreach (var g in AssetDatabase.FindAssets(name + " t:Texture2D", new[] { packRoot }))
            {
                string ap = AssetDatabase.GUIDToAssetPath(g);
                if (Path.GetFileNameWithoutExtension(ap) != name) continue;
                context.DependsOnArtifact(ap);
                var t = AssetDatabase.LoadAssetAtPath<Texture2D>(ap);
                if (t != null) return t;
            }
        return null;
    }

    static void MakeTransparent(Material m, bool urp)
    {
        if (urp)
        {
            m.SetFloat("_Surface", 1f);
            m.SetFloat("_Blend", 0f);
            m.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
        }
        else
        {
            m.SetFloat("_Mode", 3f);
            m.EnableKeyword("_ALPHAPREMULTIPLY_ON");
        }
        m.SetFloat("_SrcBlend", (float)BlendMode.SrcAlpha);
        m.SetFloat("_DstBlend", (float)BlendMode.OneMinusSrcAlpha);
        if (m.HasProperty("_SrcBlendAlpha")) m.SetFloat("_SrcBlendAlpha", (float)BlendMode.One);
        if (m.HasProperty("_DstBlendAlpha")) m.SetFloat("_DstBlendAlpha", (float)BlendMode.OneMinusSrcAlpha);
        m.SetFloat("_ZWrite", 0f);
        m.SetOverrideTag("RenderType", "Transparent");
        m.renderQueue = (int)RenderQueue.Transparent;
    }

    void OnPostprocessModel(GameObject root)
    {
        if (!IsLeader) return;
        var all = root.GetComponentsInChildren<Transform>(true);
        foreach (var t in all)
        {
            if (t.name.StartsWith("UCX_"))
            {
                var mf = t.GetComponent<MeshFilter>();
                if (mf == null || mf.sharedMesh == null) continue;
                var mc = t.gameObject.AddComponent<MeshCollider>();
                mc.sharedMesh = mf.sharedMesh;
                mc.convex = true;
                var mr = t.GetComponent<MeshRenderer>();
                if (mr != null) Object.DestroyImmediate(mr);
                Object.DestroyImmediate(mf);
                continue;
            }
            var r = t.GetComponent<Renderer>();
            if (r == null) continue;
            bool blob = t.name.EndsWith("_shadow");
            foreach (var m in r.sharedMaterials)
                if (m != null && BaseName(m.name) == "Kobo_Shadow") blob = true;
            if (blob)
            {
                r.shadowCastingMode = ShadowCastingMode.Off;
                r.receiveShadows = false;
            }
        }
    }
}
#endif

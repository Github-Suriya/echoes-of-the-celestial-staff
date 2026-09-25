# DESTINED ONE ANIMATION BASELINE NOTICE

**Classification:** TECHNICAL RETARGET BASELINE — NOT FINAL ANIMATION  
**Status:** Visually Evaluated & Rejected for Production Combat  
**Phase:** 14D  

---

## 1. Notice of Technical Limitation

The animations residing in this directory and bundled within `destined_one_animation_library.res` were derived from a medieval European knight asset (`KnightCharacter.fbx`) during Phase 14C.

While these animations successfully verified:
- Godot 4.7.2 humanoid `BoneMap` retargeting mathematics
- Relative orientation delta mapping on the 227-bone Destined One skeleton
- Root Motion Policy stripping (translation invariance)
- 3D → SubViewport → 512×512 offscreen rendering pipeline

**Visual inspection in Phase 14D confirms they are fundamentally unsuitable for production character visuals:**
1. **Locomotion Quality:** The `run` and `walk` animations exhibit sword-and-shield weight distribution, lack forward propulsion, and cause visual foot sliding and unnatural arm carriage.
2. **Staff Grip & Handling:** The animations treat the weapon as a single-handed broadsword held near the pommel. The Golden-Banded Staff visually penetrates the forearm/chest in `idle`, floats detached during `run`, and fails to engage the left hand for two-handed wushu techniques.
3. **Dodge Dynamics:** The `dodge` animation causes the character to drop vertically through the floor plane rather than executing an acrobatic, controlled combat roll.
4. **Combat Style Mismatch:** Knight broadsword slashes do not represent authentic Chinese martial arts (Wushu / Gunshu), Monkey King staff fighting, or the rapid combat cadence required by `AttackData`.

---

## 2. Policy Directive

- **DO NOT** delete or corrupt these baseline files; they serve as an archived mathematical reference for humanoid retargeting.
- **DO NOT** generate additional production 2D sprite sheets or SpriteFrames resources from these animations.
- **DO NOT** declare animations visually acceptable based solely on mathematical bone distance metrics (`hand_r distance == 0`).
- **REQUIREMENT:** A dedicated martial arts / wushu staff humanoid animation pack must be acquired and retargeted before final 2D production sprite baking can proceed.

"""Jeito de cada corpo se mexer. Medidas dos pés em pernas e das mãos em braços."""

SLAM = (
    dict(spine=(0, -22, 0), head=(0, -14, 0), hip=(0, -0.05, 0.0), arm_l=(0.3, 0.35, 0.85),
         arm_r=(0.3, 0.35, 0.85), curl=0.2),
    dict(spine=(0, 42, 0), head=(0, -18, 0), hip=(0, 0.12, -0.24), arm_l=(0.12, 0.85, -0.5),
         arm_r=(0.12, 0.85, -0.5), foot_l=(0.08, 0.3, 0), foot_r=(0.08, -0.35, 0), toe_r=20.0,
         curl=0.8),
)


def biped(folder, base=None, slam=SLAM, **more):
    """Preenche com a pose de pé o que a pancada não diz."""
    from anim_monstro import STAND, merged

    stand = merged(STAND, **(base or {}))
    return dict(
        kind="biped", folder=folder, base=base or {},
        slam=(merged(stand, **slam[0]), merged(stand, **slam[1])), **more)


def hero_clips():
    """Poses de herói: exageradas, de capa de revista."""
    from anim_monstro import FAST, SOFT, merged

    def on(change, loop, frames, ease=SOFT):
        def make(maker):
            keys = [(at, merged(maker.base, **pose), ease) for at, pose in change]
            return keys, frames, loop
        return make

    fly = dict(spine=(0, -16, 0), head=(0, -20, 0), arm_l=(0.12, 0.3, 0.95), arm_r=(0.12, 0.3, 0.95),
               foot_l=(0, -0.35, 0.18), foot_r=(0.03, -0.5, 0.3), toe_l=60.0, toe_r=60.0, curl=0.0)
    bite = dict(spine=(0, 40, 0), head=(0, -30, 0), arm_l=(0.5, 0.75, -0.2), arm_r=(0.5, 0.75, -0.2),
                foot_l=(0.2, 0.3, 0.3), foot_r=(0.2, 0.3, 0.3), hip=(0, 0, -0.2), curl=0.8)
    wind = dict(spine=(-30, -6, 0), hip=(0, -0.1, -0.12), arm_r=(0.5, -0.5, 0.2), arm_l=(0.2, 0.6, 0.0),
                foot_l=(0, 0.35, 0), foot_r=(0.05, -0.4, 0), toe_r=20.0, curl=1.2)
    punch = dict(spine=(34, 14, 0), hip=(0, 0.2, -0.16), arm_r=(0.0, 1.0, 0.05), arm_l=(0.4, -0.4, -0.4),
                 foot_l=(0, 0.45, 0), foot_r=(0.05, -0.5, 0), toe_r=40.0, curl=1.4)
    hold = dict(arm_l=(0.0, 0.5, 0.75), arm_r=(0.0, 0.5, 0.75), hip=(0, 0, -0.06))
    proud = dict(spine=(0, -10, 0), head=(0, -8, 0), arm_l=(0.35, 0.25, 0.9), arm_r=(0.45, 0.1, -0.55),
                 pole_r=(1, -0.6, 0), foot_l=(0.12, 0.05, 0), foot_r=(0.12, -0.05, 0), curl=1.4)
    dive = dict(spine=(0, 20, 0), head=(0, -34, 0), arm_r=(0.05, 0.35, -0.93), arm_l=(0.45, -0.3, 0.5),
                foot_l=(0.05, 0.2, 0.45), foot_r=(0.08, -0.5, 0.35), toe_r=60.0, curl=1.4)
    return {
        "leap": on([(0, fly), (30, merged(fly, spine=(0, 24, 0), head=(0, 6, 0)))], False, 44),
        "bite": on([(0, bite), (8, merged(bite, head=(16, -6, 0), spine=(10, 46, 0)))], True, 16),
        "strike": on([(0, {}), (7, wind), (12, punch), (24, punch), (40, {})], False, 40, FAST),
        "carry": on([(0, hold), (15, merged(hold, hip=(0, 0, -0.1)))], True, 30),
        "cheer": on([(0, proud), (30, merged(proud, arm_l=(0.3, 0.2, 0.96), spine=(4, -14, 0)))],
                    True, 60),
        "fall": on([(0, dive), (10, merged(dive, arm_l=(0.5, -0.4, 0.4)))], True, 20),
    }


def hero(base, **more):
    return biped("heroes/models", base, hero=True, extra=hero_clips(),
                 walk_base=dict(spine=(0, 16, 0), head=(0, -10, 0), hip=(0, 0.05, -0.12)),
                 **{**dict(walk_frames=36, stride=1.05, swing=0.75, lift=0.4, bob=0.06), **more})


HUNCH = dict(
    spine=(0, 20, 0), head=(0, -14, 0), hip=(0, 0, -0.1), arm_l=(0.4, 0.32, -0.82),
    arm_r=(0.4, 0.32, -0.82), curl=0.25)
HEAVY = dict(
    spine=(0, 5, 0), hip=(0, 0, -0.05), arm_l=(0.75, 0.25, -0.55), arm_r=(0.75, 0.25, -0.55),
    foot_l=(0.05, 0, 0), foot_r=(0.05, 0, 0), curl=0.4)
PROUD = dict(
    spine=(0, -3, 0), head=(0, 4, 0), arm_l=(0.38, 0.12, -0.86), arm_r=(0.38, 0.12, -0.86))

STYLES = {
    "perseguidor": biped("enemies/models", HUNCH, walk_frames=40, stride=0.75, swing=0.35),
    "controlador": biped("enemies/models", HUNCH, walk_frames=44, stride=0.6, swing=0.25),
    "tanque": biped("enemies/models", HEAVY, walk_frames=52, stride=0.7, bob=0.08, swing=0.25,
                    lift=0.2),
    "capanga_pequeno": biped("enemies/models", HEAVY, walk_frames=44, stride=0.7),
    "capanga_medio": biped("enemies/models", HEAVY, walk_frames=52, stride=0.7, bob=0.08),
    "vilao": biped("enemies/models", PROUD, walk_frames=46, stride=0.7, swing=0.3),
    "doutor": biped("enemies/models", PROUD, walk_frames=46, stride=0.65, swing=0.25),
    "matriarca": biped("enemies/models", PROUD, walk_frames=44, stride=0.7, swing=0.3),
    "investida": dict(kind="crawler", folder="enemies/models", floor=0.2, yaw=45, stride=0.4,
                      walk_frames=30),
    "atirador": dict(kind="crawler", folder="enemies/models", floor=0.2, yaw=15, stride=0.36),
    "devorador": dict(kind="crawler", folder="enemies/models", floor=0.2, stride=0.4),
    "shark": hero(PROUD),
    "quickstep": hero(PROUD, walk_frames=30, stride=1.2),
    "meteoro": hero(HEAVY),
}

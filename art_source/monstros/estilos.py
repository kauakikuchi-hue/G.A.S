"""Jeito de cada corpo se mexer. Medidas dos pés em pernas e das mãos em braços.

Os heróis têm arquivo próprio: `herois.py`.
"""

from herois import STYLES as HEROES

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


# Braço pendurado do ombro, com o cotovelo para trás, e cada andar feito para a velocidade do
# corpo no jogo.


def gait(name, scale, speed, cadence, **more):
    """`speed` em metros por segundo no jogo, com o corpo na escala `scale`."""
    return dict(name=name, speed=speed / scale, cadence=cadence, **more)


BACK = (0.25, -1, -0.1)


def body(spine=0, head=0, hip=0.0, out=0.1, front=0.1, low=0.95, **more):
    """Pose de pé: `out`, `front` e `low` são o braço pendurado, em braços."""
    arm = (out, front, -low)
    return {**dict(spine=(0, spine, 0), head=(0, head, 0), hip=(0, 0, hip), arm_l=arm, arm_r=arm,
                   pole_l=BACK, pole_r=BACK, curl=0.3), **more}


def paws(lead, duty, ahead=0.62, lift=0.3, **more):
    """As duas mãos no chão, a direita `lead` do ciclo depois da esquerda."""
    one = dict(duty=duty, ahead=ahead, lift=lift, palm=0.12, grip=0.15, fingers=(0, 1, -0.25),
               face=(0, 0, -1), **more)
    start = one.pop("start", 0.55)
    return dict(l=dict(one, phase=start), r=dict(one, phase=start + lead))


GHOUL = body(spine=26, head=-16, hip=-0.13, out=0.1, front=0.2, low=0.9, curl=0.35)
FOURS = body(spine=58, head=-48, hip=-0.3, out=0.1, front=0.3, low=0.8, hips=(0, 14, 0),
             pole_l=(0.5, -1, 0.2), pole_r=(0.5, -1, 0.2))
LURK = dict(FOURS, spine=(0, 40, 0), head=(0, -36, 0), hip=(0, -0.1, -0.42),
            arm_l=(0.1, 0.62, -0.7), arm_r=(0.16, 0.45, -0.8), foot_l=(0.1, 0.2, 0),
            foot_r=(0.1, -0.2, 0), toe_r=20.0)
SLACK = body(spine=22, head=6, hip=-0.08, out=0.08, front=0.16, low=0.94, curl=0.15)
APE = body(spine=16, head=-8, hip=-0.06, out=0.3, front=0.3, low=0.85, foot_l=(0.05, 0, 0),
           foot_r=(0.05, 0, 0), curl=0.5)
THUG = body(spine=7, head=-3, hip=-0.05, out=0.2, front=0.1, low=0.93, foot_l=(0.02, 0, 0),
            foot_r=(0.02, 0, 0), curl=0.7)
BRUTE = body(spine=10, head=-4, hip=-0.06, out=0.24, front=0.12, low=0.92, foot_l=(0.03, 0, 0),
             foot_r=(0.03, 0, 0), curl=0.6)
LORD = body(spine=2, head=3, hip=-0.04, out=0.2, front=0.06, low=0.95, curl=0.5)
CALM = body(spine=-2, head=5, hip=-0.02, out=0.12, front=0.05, low=0.96, curl=0.25)
QUEEN = body(spine=-3, head=4, hip=-0.02, out=0.14, front=0.06, low=0.96, curl=0.3)
CHASE = dict(spine=(0, 46, 0), head=(0, -36, 0), hip=(0, 0.1, -0.2), arm_l=(0.12, 0.3, -0.8),
             arm_r=(0.12, 0.3, -0.8), foot_l=(-0.05, 0, 0), foot_r=(-0.05, 0, 0))

STYLES = {
    "perseguidor": biped("enemies/models", GHOUL, lurk=LURK, gaits=[
        gait("walk", 3.4, 1.0, 0.85, limp=0.75, duty=(0.68, 0.52), swing=(0.12, 0.2), sway=0.1,
             loll=9, base=dict(head=(0, 4, 6))),
        gait("trot", 3.4, 3.4, 1.9, duty=(0.5, 0.5), lift=0.24, swing=(0.34, 0.34), nod=5),
        gait("run", 3.4, 5.6, 2.3, run=True, base=CHASE, swing=(0.5, 0.5)),
        gait("prowl", 3.1, 4.2, 2.1, base=FOURS, duty=(0.5, 0.5), lift=0.2, nod=2, twist=9,
             chest=12, plant=paws(0.5, 0.52)),
        gait("dash", 3.1, 6.0, 2.3, run=True, base=FOURS, duty=(0.3, 0.3), apart=0.12, bend=12,
             bob=0.09, twist=0, chest=0, plant=paws(0.12, 0.3)),
    ]),
    "controlador": biped("enemies/models", SLACK, gaits=[
        gait("walk", 2.7, 1.1, 0.8, limp=0.5, duty=(0.66, 0.58), swing=(0.1, 0.16), sway=0.1,
             nod=6, loll=10, lag=0.14),
        gait("run", 2.7, 2.8, 1.3, limp=0.35, duty=(0.56, 0.5), swing=(0.22, 0.3), sway=0.08,
             nod=8, loll=9, lag=0.14, chest=13, base=dict(spine=(0, 30, 0), hip=(0, 0.05, -0.1))),
    ]),
    "tanque": biped("enemies/models", APE, gaits=[
        gait("walk", 3.7, 1.1, 1.05, duty=(0.68, 0.68), lift=0.16, sway=0.2, roll=8, chest=7,
             swing=(0.2, 0.2)),
        gait("run", 3.7, 2.6, 1.9, duty=(0.56, 0.56), lift=0.24, sway=0.18, roll=10, chest=11,
             bob=0.08, swing=(0.4, 0.4), base=dict(spine=(0, 26, 0), head=(0, -16, 0))),
    ]),
    "capanga_pequeno": biped("enemies/models", THUG, gaits=[
        gait("walk", 2.6, 1.6, 0.85, swing=(0.3, 0.16), sway=0.05, roll=4),
        gait("trot", 2.6, 3.0, 1.3, duty=(0.52, 0.52), swing=(0.4, 0.25), up=0.14, lift=0.2),
        gait("run", 2.6, 5.0, 1.5, run=True, swing=(0.62, 0.36), roll=6, up=0.3,
             base=dict(spine=(0, 20, 5), head=(0, -12, -4), hip=(0, 0.06, -0.12), curl=1.1,
                       arm_l=(0.16, 0.22, -0.72), arm_r=(0.24, 0.16, -0.82))),
    ]),
    "capanga_medio": biped("enemies/models", BRUTE, gaits=[
        gait("walk", 4.6, 1.4, 0.65, limp=0.35, duty=(0.66, 0.6), swing=(0.2, 0.12), sway=0.12,
             roll=5),
        gait("run", 4.6, 3.5, 1.1, limp=0.3, duty=(0.54, 0.48), swing=(0.35, 0.26), sway=0.1,
             roll=7, chest=12, bob=0.06, lift=0.2,
             base=dict(spine=(0, 20, 6), head=(0, -12, -5), hip=(0, 0.05, -0.12))),
    ]),
    "vilao": biped("enemies/models", LORD, gaits=[
        gait("walk", 4.8, 2.0, 0.9, swing=(0.3, 0.2), sway=0.08, roll=5, chest=12),
        gait("run", 4.8, 4.8, 1.3, run=True, duty=(0.42, 0.42), swing=(0.5, 0.32), roll=6, chest=18,
             base=dict(spine=(0, 20, 4), head=(0, -12, -3), hip=(0, 0.06, -0.12), curl=1.1)),
    ]),
    "doutor": biped("enemies/models", CALM, gaits=[
        gait("walk", 3.3, 1.8, 0.7, swing=(0.14, 0.12), sway=0.02, roll=1, chest=3, twist=4, nod=1),
        gait("run", 3.3, 4.4, 1.05, duty=(0.5, 0.5), lift=0.2, swing=(0.24, 0.2), sway=0.02, roll=2,
             chest=5, nod=1, bob=0.03, base=dict(spine=(0, 12, 0), head=(0, -4, 0),
                                                 hip=(0, 0.05, -0.08))),
    ]),
    "matriarca": biped("enemies/models", QUEEN, gaits=[
        gait("walk", 3.4, 2.0, 0.75, swing=(0.16, 0.26), sway=0.08, roll=6, twist=9, chest=10,
             base=dict(foot_l=(-0.08, 0, 0), foot_r=(-0.08, 0, 0))),
        gait("run", 3.4, 5.2, 1.2, run=True, duty=(0.44, 0.44), swing=(0.3, 0.5), roll=6, chest=14,
             base=dict(spine=(0, 16, 0), head=(0, -8, 0), hip=(0, 0.06, -0.1),
                       foot_l=(-0.08, 0, 0), foot_r=(-0.08, 0, 0))),
    ]),
    "investida": dict(kind="crawler", folder="enemies/models", floor=0.2, yaw=45, gaits=[
        gait("walk", 1.9, 1.6, 1.4, duty=0.66, sway=0.03, roll=4),
        gait("run", 1.9, 4.2, 2.4, duty=0.5, lift=0.2, bob=0.04, sway=0.03, roll=5, pitch=4),
        gait("side", 1.9, 2.5, 2.0, side=True, duty=0.55, lift=0.18, bob=0.03, roll=3),
    ]),
    "atirador": dict(kind="crawler", folder="enemies/models", floor=0.2, yaw=15, gaits=[
        gait("walk", 2.4, 1.2, 0.8, duty=0.7, lift=0.22, bob=0.015),
        gait("run", 2.4, 3.2, 1.6, duty=0.56, lift=0.26, bob=0.03, roll=2),
        gait("side", 2.4, 2.2, 1.3, side=True, duty=0.6, lift=0.24, bob=0.02),
        gait("tread", 2.6, 2.8, 1.25, duty=0.6, lift=0.34, bob=0.045, roll=4, sway=0.04),
    ]),
    "devorador": dict(
        kind="crawler", folder="enemies/models", floor=0.2, fall="side",
        legs=[["bone_6", "bone_7", "bone_8", "bone_9"], ["bone_10", "bone_11", "bone_12", "bone_13"]],
        graft=dict(
            bones=[("tripo::0_Right_Limb_%d" % i, "tripo::2_Left_Limb_%d" % i) for i in range(3)],
            swap=[("bone_10", "bone_6"), ("bone_11", "bone_7"), ("bone_12", "bone_8"),
                  ("bone_13", "bone_9"), ("bone_19", "tripo::1_Left_Limb_0"),
                  ("bone_20", "tripo::1_Left_Limb_1"), ("bone_21", "bone_16")]),
        gaits=[
            gait("walk", 1.9, 1.4, 1.2, duty=0.64, lift=0.2, sway=0.06, roll=7, bob=0.03, head=5),
            gait("run", 1.9, 3.6, 2.4, duty=0.46, lift=0.3, sway=0.05, roll=7, bob=0.05, head=6),
            gait("gallop", 1.9, 5.8, 2.7, duty=0.3, lift=0.4, bob=0.1, pitch=9, rock=0.08, head=0,
                 roll=0, gallop=True),
        ]),
    **{name: dict(kind="hero", folder="heroes/models", **more) for name, more in HEROES.items()},
}

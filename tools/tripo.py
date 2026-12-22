"""Fala com a API da Tripo3D (site internacional). Só usa a biblioteca padrão do Python.

A chave vem da variável de ambiente TRIPO_API_KEY e nunca é mostrada.

    python tools/tripo.py saldo
    python tools/tripo.py tpose  references/recortes/agente_1.png  art_source/agente_1
    python tools/tripo.py modelo <task_id da imagem>  art_source/agente_1
    python tools/tripo.py rig    <task_id do modelo>  art_source/agente_1
    python tools/tripo.py animar <task_id do rig>     art_source/agente_1  idle run slash shoot hurt

Os arquivos ficam só 7 dias no servidor: cada passo baixa o resultado na hora.
"""

import json
import os
import sys
import time
import urllib.error
import urllib.request
import uuid

BASE = "https://openapi.tripo3d.ai/v3"
FACES = 8000
TPOSE_PROMPT = (
    "Same chibi soldier character, full body, front view, symmetrical T-pose with arms straight "
    "out to the sides, legs slightly apart, empty hands. Black uniform, black helmet with the "
    "white number 1, gas mask with round lenses and front filter. Remove the binoculars. "
    "One character only, plain white background, soft even light, no shadows."
)


def key():
    value = os.environ.get("TRIPO_API_KEY", "")
    if not value and os.name == "nt":
        import winreg

        try:
            with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as env:
                value = winreg.QueryValueEx(env, "TRIPO_API_KEY")[0]
        except OSError:
            value = ""
    if not value:
        sys.exit("TRIPO_API_KEY não está configurada.")
    return value.strip()


def call(path, body=None, headers=None, data=None):
    if body is not None:
        data = json.dumps(body).encode()
        headers = {"Content-Type": "application/json"}
    request = urllib.request.Request(BASE + path, data=data, headers=headers or {})
    request.add_header("Authorization", "Bearer " + key())
    try:
        with urllib.request.urlopen(request, timeout=60) as reply:
            return json.load(reply)["data"]
    except urllib.error.HTTPError as error:
        sys.exit(f"Tripo respondeu {error.code}: {error.read().decode(errors='replace')[:400]}")


def upload(path):
    mark = uuid.uuid4().hex
    with open(path, "rb") as file:
        content = file.read()
    head = (
        f'--{mark}\r\nContent-Disposition: form-data; name="file"; '
        f'filename="{os.path.basename(path)}"\r\nContent-Type: image/png\r\n\r\n'
    )
    data = head.encode() + content + f"\r\n--{mark}--\r\n".encode()
    kind = {"Content-Type": f"multipart/form-data; boundary={mark}"}
    return call("/files", data=data, headers=kind)["file_token"]


def run(path, body, folder, name):
    """Cria a tarefa, espera e baixa tudo o que ela devolver."""
    task = call(path, body)["task_id"]
    print("tarefa:", task, flush=True)
    while True:
        result = call(f"/tasks/{task}")
        if result["status"] not in ("queued", "running", "pending", "processing"):
            break
        time.sleep(4)
    print("estado:", result["status"], "| créditos:", result.get("credits_consumed"))
    if result["status"] != "success":
        sys.exit(json.dumps(result, ensure_ascii=False)[:600])
    os.makedirs(folder, exist_ok=True)
    for field, url in result["output"].items():
        if not (isinstance(url, str) and url.startswith("https://")):
            continue
        ending = os.path.splitext(url.split("?")[0])[1] or ".bin"
        target = os.path.join(folder, f"{name}_{field.removesuffix('_url')}{ending}")
        # O link é temporário e já vem assinado: a chave não vai junto.
        urllib.request.urlretrieve(url, target)
        print("baixado:", target)


def main(args):
    if not args or args[0] not in ("saldo", "tpose", "modelo", "rig", "animar"):
        sys.exit(__doc__)
    step = args[0]
    if step == "saldo":
        print(call("/account/balance")["balance"], "créditos")
        return
    if len(args) < 3 or (step == "animar" and len(args) < 4):
        sys.exit(__doc__)
    source, folder = args[1], args[2]
    if step == "tpose":
        body = {"input": upload(source), "model": "chat_image_2", "prompt": TPOSE_PROMPT}
        body.update(size="1024x1024", quality="medium")
        run("/generation/image-to-image", body, folder, "tpose")
    elif step == "modelo":
        body = {"input": source, "model": "P1-20260311", "face_limit": FACES}
        run("/generation/image-to-model", body, folder, "modelo")
    elif step == "rig":
        body = {"input": source, "model": "v3.0-20260909", "rig_type": "biped", "spec": "mixamo"}
        run("/animations/rig", body, folder, "rig")
    else:
        names = [f"preset:{name}" for name in args[3:]]
        body = {"input": source, "animations": names, "animate_in_place": True}
        run("/animations/retarget", body, folder, "anim")


if __name__ == "__main__":
    main(sys.argv[1:])

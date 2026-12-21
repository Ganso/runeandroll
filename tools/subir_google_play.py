#!/usr/bin/env python3
"""
tools/subir_google_play.py
Sube y publica automáticamente el Android App Bundle (.aab) oficial a Google Play Console
utilizando la Google Play Developer API (androidpublisher v3).

Soporta dos métodos de autenticación:
  1. OAuth 2.0 (Recomendado si hay políticas de empresa bloqueando claves de cuenta de servicio):
     - Usa un ID de cliente OAuth ("App de escritorio") descargado en ~/copias-seguridad-claves/client_secret.json
     - Se autoriza una sola vez en el navegador y almacena un token permanente en google-play-token.json.
  2. Cuenta de servicio (Service Account JSON):
     - Archivo ~/copias-seguridad-claves/google-play-api.json

Uso:
  python3 tools/subir_google_play.py [AAB_PATH] [OPCIONES]

Ejemplos:
  # Subida estándar a producción:
  python3 tools/subir_google_play.py build/runeandroll.aab

  # Subida a la pista de pruebas internas (internal):
  python3 tools/subir_google_play.py build/runeandroll.aab --track=internal

  # Subida como borrador (draft) para revisar en la consola antes de lanzar:
  python3 tools/subir_google_play.py build/runeandroll.aab --status=draft

  # Subida con notas de versión personalizadas:
  python3 tools/subir_google_play.py build/runeandroll.aab --notes "Mejoras de rendimiento y mapa ampliado"

  # Lanzamiento escalonado al 20% de usuarios:
  python3 tools/subir_google_play.py build/runeandroll.aab --rollout 0.2
"""

import argparse
import glob
import json
import os
import re
import sys
import subprocess

try:
    from google.oauth2 import service_account
    from google.oauth2.credentials import Credentials as UserCredentials
    from google_auth_oauthlib.flow import InstalledAppFlow
    from google.auth.transport.requests import Request
    from googleapiclient.discovery import build
    from googleapiclient.http import MediaFileUpload
    from googleapiclient.errors import HttpError
except ImportError as exc:
    print(f"ERROR: Faltan librerías de Google API en Python: {exc}", file=sys.stderr)
    print("Instálalas en el sistema con:", file=sys.stderr)
    print("  sudo apt install -y python3-googleapi python3-google-auth python3-google-auth-oauthlib", file=sys.stderr)
    sys.exit(1)

SCOPES = ['https://www.googleapis.com/auth/androidpublisher']
DEFAULT_PACKAGE = 'com.geesebumps.runeandroll'
DEFAULT_AAB = 'build/runeandroll.aab'
KEY_DIRS = [
    os.path.expanduser('~/codigo/automatizaciones/claves'),
    os.path.expanduser('~/copias-seguridad-claves'),
]


def resolver_credenciales(ruta_especifica=None):
    """
    Obtiene credenciales válidas en orden de prioridad:
      1. Token de usuario OAuth ya autorizado (google-play-token.json en KEY_DIRS)
      2. Archivo especificado por argumento o variable de entorno
      3. Cuenta de servicio o cliente OAuth en KEY_DIRS/*.json
    """
    for d in KEY_DIRS:
        os.makedirs(d, exist_ok=True)

    # 1. Comprobar si ya existe un token OAuth guardado
    for d in KEY_DIRS:
        token_path = os.path.join(d, 'google-play-token.json')
        if os.path.isfile(token_path):
            try:
                creds = UserCredentials.from_authorized_user_file(token_path, SCOPES)
                if creds:
                    if creds.expired and creds.refresh_token:
                        print("--> Renovando token OAuth existente...")
                        creds.refresh(Request())
                        with open(token_path, 'w', encoding='utf-8') as f:
                            f.write(creds.to_json())
                    if creds.valid:
                        return creds, f"Token OAuth de usuario ({token_path})"
            except Exception as e:
                print(f"Aviso al leer token OAuth en {token_path}: {e}")

    # 2. Localizar archivo JSON candidato
    candidato = None
    if ruta_especifica:
        ruta = os.path.abspath(os.path.expanduser(ruta_especifica))
        if os.path.isfile(ruta):
            candidato = ruta
        else:
            raise FileNotFoundError(f"No existe el archivo especificado: {ruta}")

    if not candidato:
        env_key = os.environ.get('GOOGLE_PLAY_KEY_FILE') or os.environ.get('GOOGLE_PLAY_SERVICE_ACCOUNT_JSON')
        if env_key and os.path.isfile(os.path.expanduser(env_key)):
            candidato = os.path.abspath(os.path.expanduser(env_key))

    if not candidato:
        for d in KEY_DIRS:
            default_sa = os.path.join(d, 'google-play-api.json')
            default_oauth = os.path.join(d, 'client_secret.json')
            if os.path.isfile(default_sa):
                candidato = default_sa
                break
            elif os.path.isfile(default_oauth):
                candidato = default_oauth
                break

    if not candidato:
        for d in KEY_DIRS:
            if os.path.isdir(d):
                archivos = sorted(glob.glob(os.path.join(d, '*.json')))
                for a in archivos:
                    if os.path.basename(a) == 'google-play-token.json':
                        continue
                    try:
                        with open(a, 'r', encoding='utf-8') as f:
                            data = json.load(f)
                            if data.get('type') == 'service_account' or 'installed' in data or 'web' in data:
                                candidato = a
                                break
                    except Exception:
                        continue
                if candidato:
                    break

    if not candidato:
        return None, None

    # 3. Determinar si el archivo es Cuenta de Servicio o Cliente OAuth
    with open(candidato, 'r', encoding='utf-8') as f:
        data = json.load(f)

    if data.get('type') == 'service_account':
        creds = service_account.Credentials.from_service_account_file(candidato, scopes=SCOPES)
        return creds, f"Cuenta de servicio ({os.path.basename(candidato)})"

    if 'installed' in data or 'web' in data:
        print(f"--> Detectado cliente OAuth: {os.path.basename(candidato)}")
        print("--> Abriendo el navegador para autorizar con tu cuenta de Google...")
        flow = InstalledAppFlow.from_client_secrets_file(candidato, SCOPES)
        creds = flow.run_local_server(port=0)
        with open(TOKEN_FILE, 'w', encoding='utf-8') as f:
            f.write(creds.to_json())
        os.chmod(TOKEN_FILE, 0o600)
        print(f"✓ Token permanente generado y guardado en: {TOKEN_FILE}")
        return creds, f"OAuth Autorizado ({TOKEN_FILE})"

    return None, None


def obtener_info_proyecto():
    """Lee el nombre de versión y código desde export_presets.cfg si existe."""
    info = {'version_name': '0.8.12', 'version_code': None, 'package': DEFAULT_PACKAGE}
    cfg_path = os.path.join(os.path.dirname(__file__), '..', 'export_presets.cfg')
    if os.path.isfile(cfg_path):
        with open(cfg_path, 'r', encoding='utf-8') as f:
            content = f.read()
            m_code = re.search(r'version/code=(\d+)', content)
            if m_code:
                info['version_code'] = int(m_code.group(1))
            m_name = re.search(r'version/name="([^"]+)"', content)
            if m_name:
                info['version_name'] = m_name.group(1)
            m_pkg = re.search(r'package/unique_name="([^"]+)"', content)
            if m_pkg:
                info['package'] = m_pkg.group(1)
    return info


def preparar_notas_version(texto_notas, version_name):
    """Genera la estructura de notas de versión para Google Play (máx 500 caracteres)."""
    if not texto_notas:
        texto_notas = f"Notrunner v{version_name}: Mejoras de jugabilidad y rendimiento."
    
    # «texto en español ||| text in English»: cada idioma con el suyo; sin separador, el mismo en todos.
    partes = [p.strip() for p in texto_notas.split("|||")]
    es, en = partes[0], partes[-1]

    def recorta(t):
        return t if len(t) <= 500 else t[:497] + "..."

    return [
        {'language': 'es-ES', 'text': recorta(es)},
        {'language': 'es-419', 'text': recorta(es)},
        {'language': 'en-US', 'text': recorta(en)}
    ]


def subir_aab(
    aab_path,
    credentials,
    auth_desc,
    package_name=DEFAULT_PACKAGE,
    track='production',
    status='completed',
    user_fraction=None,
    release_notes=None,
    version_name=None,
    version_code=None,
    dry_run=False
):
    tamanio_mb = 0.0
    if aab_path and os.path.isfile(aab_path):
        tamanio_mb = os.path.getsize(aab_path) / (1024 * 1024)
    elif version_code is None:
        print(f"ERROR: No se encuentra el archivo AAB en: {aab_path}", file=sys.stderr)
        print("Ejecuta antes: ./tools/export_play_aab.sh o especifica --version-code para reutilizar uno existente.", file=sys.stderr)
        sys.exit(1)

    print("=" * 65)
    print("GOOGLE PLAY AUTO-PUBLISHER — Notrunner")
    print("=" * 65)
    print(f"  Paquete:     {package_name}")
    if aab_path and os.path.isfile(aab_path):
        print(f"  Archivo AAB: {aab_path} ({tamanio_mb:.1f} MB)")
    if version_code:
        print(f"  Código:      {version_code} (reutilización de bundle existente)")
    print(f"  Pista:       {track}")
    print(f"  Estado:      {status}")
    if user_fraction is not None:
        print(f"  Despliegue:  {user_fraction * 100:.1f}%")
    print(f"  Credencial:  {auth_desc}")
    print("=" * 65)

    if dry_run:
        print("MODO DRY-RUN: Verificación de archivos completada. No se conecta a la API.")
        return

    import socket
    socket.setdefaulttimeout(1200)  # 20 minutes socket timeout
    try:
        service = build('androidpublisher', 'v3', credentials=credentials, cache_discovery=False)
    except Exception as e:
        print(f"ERROR al conectar con Google Play API: {e}", file=sys.stderr)
        sys.exit(1)

    edit_id = None
    try:
        # 1. Iniciar sesión de edición (Edit)
        print(f"--> [1/4] Creando sesión de edición para '{package_name}'...")
        edit_request = service.edits().insert(body={}, packageName=package_name)
        edit_response = edit_request.execute()
        edit_id = edit_response['id']
        print(f"    Sesión de edición iniciada (ID: {edit_id})")

        # 2. Subir o reutilizar el bundle (.aab)
        if version_code is not None:
            print(f"--> [2/4] Asignando bundle existente con código {version_code}...")
        else:
            print(f"--> [2/4] Subiendo AAB ({tamanio_mb:.1f} MB) a Google Play...")
            media = MediaFileUpload(
                aab_path,
                mimetype='application/octet-stream',
                resumable=True,
                chunksize=1024 * 1024 * 5  # Chunks de 5 MB
            )
            bundle_upload_request = service.edits().bundles().upload(
                packageName=package_name,
                editId=edit_id,
                media_body=media
            )
            try:
                print("    Subiendo paquetes por bloques de 5 MB...")
                bundle_response = None
                while bundle_response is None:
                    status_chunk, bundle_response = bundle_upload_request.next_chunk()
                    if status_chunk:
                        print(f"    Progreso subida AAB: {int(status_chunk.progress() * 100)}%")
                version_code = bundle_response.get('versionCode')
                sha256 = bundle_response.get('sha256', 'desconocido')
                print(f"✓ AAB cargado correctamente.")
                print(f"  versionCode asignado: {version_code}")
                print(f"  SHA-256: {sha256[:16]}...")
            except HttpError as upload_err:
                err_msg = upload_err.content.decode('utf-8', errors='ignore')
                m = re.search(r'version code (\d+)', err_msg, re.IGNORECASE)
                if m:
                    version_code = int(m.group(1))
                    print(f"ℹ El bundle con código {version_code} ya existe en Google Play.")
                    print(f"  Reutilizando versión {version_code} para asignar a la pista '{track}'...")
                else:
                    raise upload_err

        # 3. Asignar versión a la pista (Track)
        print(f"--> [3/4] Configurando pista '{track}' (estado: {status})...")
        release_name = f"v{version_name}" if version_name else f"v{version_code}"
        
        release_dict = {
            'name': release_name,
            'versionCodes': [str(version_code)],
            'status': status,
        }

        if user_fraction is not None and status == 'inProgress':
            release_dict['userFraction'] = float(user_fraction)

        release_dict['releaseNotes'] = preparar_notas_version(release_notes, version_name or str(version_code))

        track_body = {
            'track': track,
            'releases': [release_dict]
        }

        service.edits().tracks().update(
            packageName=package_name,
            editId=edit_id,
            track=track,
            body=track_body
        ).execute()
        print(f"✓ Pista '{track}' actualizada con versión {release_name}.")

        # 4. Confirmar cambios (Commit Edit)
        print(f"--> [4/4] Confirmando sesión de edición en Google Play Console...")
        service.edits().commit(
            packageName=package_name,
            editId=edit_id
        ).execute()
        print("=" * 65)
        print("✓ PUBLICACIÓN EN GOOGLE PLAY COMPLETADA CON ÉXITO")
        print(f"  Aplicación:   https://play.google.com/store/apps/details?id={package_name}")
        print(f"  Pista:        {track}")
        print(f"  Versión:      {release_name} (código {version_code})")
        print(f"  Estado:       {status}")
        print("=" * 65)

    except HttpError as err:
        print(f"\nERROR de la API de Google Play ({err.resp.status}): {err.content.decode('utf-8', errors='ignore')}", file=sys.stderr)
        if edit_id:
            try:
                print("Cancelando sesión de edición pendiente...")
                service.edits().delete(packageName=package_name, editId=edit_id).execute()
            except Exception:
                pass
        sys.exit(1)
    except Exception as e:
        print(f"\nERROR inesperado durante la subida: {e}", file=sys.stderr)
        if edit_id:
            try:
                service.edits().delete(packageName=package_name, editId=edit_id).execute()
            except Exception:
                pass
        sys.exit(1)


def mostrar_guia_configuracion(aab_path):
    print("=" * 65, file=sys.stderr)
    print("AVISO: No se han encontrado credenciales para Google Play API.", file=sys.stderr)
    print("=" * 65, file=sys.stderr)
    print("Tienes dos alternativas sencillas para autenticarte:", file=sys.stderr)
    print("", file=sys.stderr)
    print("OPCIÓN A (Recomendada: ID de cliente OAuth de escritorio):", file=sys.stderr)
    print("  Evita problemas con políticas de empresa y usa tu propia cuenta de usuario.", file=sys.stderr)
    print("  1. En Google Cloud Console (https://console.cloud.google.com/):", file=sys.stderr)
    print("     Ve a 'APIs y servicios' > 'Credenciales'.", file=sys.stderr)
    print("  2. Pulsa 'Crear credenciales' > 'ID de cliente de OAuth'.", file=sys.stderr)
    print("  3. Elige Tipo de aplicación: 'App de escritorio' y pulsa Crear.", file=sys.stderr)
    print("  4. Descarga el JSON y guárdalo como: ~/copias-seguridad-claves/client_secret.json", file=sys.stderr)
    print("  5. Al ejecutar este script, se abrirá el navegador para autorizar una única vez.", file=sys.stderr)
    print("", file=sys.stderr)
    print("OPCIÓN B (Cuenta de servicio tradicional):", file=sys.stderr)
    print("  1. Crea un proyecto en Google Cloud con la opción Organización: 'Sin organización'.", file=sys.stderr)
    print("  2. Crea la cuenta de servicio y descarga la clave JSON en:", file=sys.stderr)
    print(f"     {DEFAULT_KEY_DIR}/google-play-api.json", file=sys.stderr)
    print("=" * 65, file=sys.stderr)
    print(f"El archivo AAB firmado está listo en: {aab_path}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(
        description="Publica automáticamente un archivo AAB en Google Play Console."
    )
    parser.add_argument(
        'aab',
        nargs='?',
        default=DEFAULT_AAB,
        help=f"Ruta al archivo AAB generado (por defecto: {DEFAULT_AAB})"
    )
    parser.add_argument(
        '--key',
        dest='key_path',
        help="Ruta al archivo JSON de credenciales (cuenta de servicio o cliente OAuth)."
    )
    parser.add_argument(
        '--package',
        default=DEFAULT_PACKAGE,
        help=f"Nombre de paquete Android (por defecto: {DEFAULT_PACKAGE})"
    )
    parser.add_argument(
        '--track',
        default='internal',
        choices=['production', 'beta', 'alpha', 'internal'],
        help="Pista de destino en Play Console (production, beta, alpha, internal. Por defecto: production)"
    )
    parser.add_argument(
        '--status',
        default='completed',
        choices=['completed', 'draft', 'inProgress', 'halted'],
        help="Estado de la versión: completed (lanzada), draft (borrador), inProgress (escalonada)"
    )
    parser.add_argument(
        '--rollout',
        type=float,
        dest='user_fraction',
        help="Fracción de usuarios para despliegue escalonado (0.05 a 0.50). Requiere --status=inProgress"
    )
    parser.add_argument(
        '--notes',
        dest='release_notes',
        help="Texto de notas de versión (máx 500 caracteres)."
    )
    parser.add_argument(
        '--version-name',
        help="Nombre de versión visible (ej: 0.8.12)."
    )
    parser.add_argument(
        '--version-code',
        type=int,
        help="Código numérico de versión ya existente en Google Play para promocionar a otra pista sin re-subir."
    )
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help="Verifica parámetros y archivos sin realizar llamadas a la API de Google."
    )

    args = parser.parse_args()
    studio = os.environ.get("GEESEBUMPS_STUDIO") or os.path.expanduser("~/codigo/geesebumps-studio")
    guard = os.path.join(studio, "controles", "distribucion.py")
    subprocess.run([sys.executable, guard, "--", args.aab], check=True)

    info = obtener_info_proyecto()
    version_name = args.version_name or info.get('version_name')

    if args.user_fraction is not None and args.status != 'inProgress':
        args.status = 'inProgress'

    credentials, auth_desc = resolver_credenciales(args.key_path)

    if not credentials:
        mostrar_guia_configuracion(args.aab)
        sys.exit(2)

    subir_aab(
        aab_path=args.aab,
        credentials=credentials,
        auth_desc=auth_desc,
        package_name=args.package,
        track=args.track,
        status=args.status,
        user_fraction=args.user_fraction,
        release_notes=args.release_notes,
        version_name=version_name,
        version_code=args.version_code,
        dry_run=args.dry_run
    )


if __name__ == '__main__':
    main()

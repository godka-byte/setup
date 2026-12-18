# Kiosk com Cage (Wayland): opções

Cage é um compositor Wayland (baseado em wlroots) que roda **um único app em tela cheia**.
Uso básico: `cage -- <app>`

---

## 1. Onde colocar o kiosk

### 1.1 Instalar no PC (SSD/HD): recomendado para kiosk fixo
- Mais rápido e confiável que pendrive.
- Dá para atualizar sistema e app normalmente (`pacman`, `git pull`).
- Tem persistência (dados, config, logs).
- Mais simples: não precisa de archiso.

### 1.2 Instalar no PC mantendo o Omarchy (dual)
- Uma entrada de boot, ou uma TTY, só para o kiosk.
- O desktop continua intacto.
- Bom se o PC também é de uso pessoal.

### 1.3 Imagem live no pendrive (archiso, read-only)
- Mesma imagem em vários pendrives.
- Aguenta desligar da tomada sem corromper.
- Bom para levar o kiosk a PCs que você não quer alterar.
- Sem persistência (a menos que você configure uma partição extra).

### 1.4 Arch instalado no pendrive (pacstrap)
- Tem persistência, como no PC.
- O pendrive desgasta e pode corromper (logs e cache).
- Só vale se precisa ser portátil e atualizável.

---

## 2. Como montar o sistema

### 2.1 `archinstall` minimal
- Perfil minimal, sem desktop.
- Mais rápido, menos controle.

### 2.2 Instalação manual (pacstrap)
- Pacotes: `base linux linux-firmware cage mesa seatd` + bootloader + rede.
- Controle total.

### 2.3 Perfil archiso customizado
```
profile/
├── packages.x86_64
├── profiledef.sh
└── airootfs/
    ├── etc/systemd/system/kiosk.service
    ├── etc/systemd/system/getty@tty1.service.d/autologin.conf
    └── opt/meuapp/
```
Build: `sudo mkarchiso -v -w /tmp/work -o out/ profile/`
Gravar: `sudo dd if=out/*.iso of=/dev/sdX bs=4M status=progress oflag=sync`

---

## 3. Como o kiosk inicia

### 3.1 Autologin na tty1 + `.bash_profile`
- O usuário `kiosk` loga sozinho e o profile executa `exec cage -- meu-app`.
- Simples, poucos arquivos.

### 3.2 `kiosk.service` (systemd): recomendado
```ini
[Unit]
After=systemd-user-sessions.service
Conflicts=getty@tty1.service
After=getty@tty1.service

[Service]
User=kiosk
PAMName=login
TTYPath=/dev/tty1
StandardInput=tty
UtmpIdentifier=tty1
ExecStart=/usr/bin/cage -- /opt/meuapp/run
Restart=always

[Install]
WantedBy=graphical.target
```
- Reinicia o app se ele crashar.
- Ativar: `systemctl enable kiosk.service` e `systemctl set-default graphical.target`

### 3.3 greetd com autologin
- Alternativa se você já usa greetd.
- Config: `initial_session` com `command = "cage -- meu-app"`.

---

## 4. Tipo do app

### 4.1 Página web (Chromium/Firefox)
```
cage -- chromium --kiosk --ozone-platform=wayland https://exemplo.com
cage -- firefox --kiosk https://exemplo.com
```

### 4.2 App nativo (Qt, GTK, Rust, Go...)
- Rode direto: `cage -- /opt/meuapp/run`
- Qt precisa de `QT_QPA_PLATFORM=wayland`.

### 4.3 Electron
- Flags: `--ozone-platform=wayland --enable-features=UseOzonePlatform`

### 4.4 App X11 (via XWayland)
- Funciona, mas prefira nativo Wayland.

---

## 5. Endurecimento (hardening)

### 5.1 Segurança
1. Usuário `kiosk` sem sudo e sem senha de login interativo.
2. Cage sem `-s` (impede a troca de TTY com Ctrl+Alt+Fn).
3. Desabilitar SSH, ou deixar só com chave.
4. Desabilitar getty nas outras TTYs.

### 5.2 Robustez
1. `Restart=always` no serviço.
2. Root em read-only, ou overlayfs, para aguentar queda de energia.
3. Logs no `tmpfs` (`Storage=volatile` no journald).
4. Watchdog (`WatchdogSec=`) se o app suportar.

### 5.3 Extras
1. Esconder o cursor (`-m last` no cage, ou tema de cursor invisível).
2. Splash de boot (plymouth).
3. Desligar a tela / DPMS conforme a necessidade.
4. Rede: `systemd-networkd` ou `iwd`.
5. Áudio: `pipewire` + `wireplumber`.

---

## 6. Testar antes de gravar

### 6.1 VM (QEMU)
```
qemu-system-x86_64 -enable-kvm -m 2G -cdrom out/*.iso -vga virtio
```

### 6.2 Dentro de uma sessão Wayland existente
- `cage -- meu-app` aninhado, só para checar o app.

### 6.3 TTY real
- Ctrl+Alt+F3, logar e rodar `cage -- meu-app`.

---

## 7. Combinações sugeridas

| Cenário | Onde (1) | Montagem (2) | Início (3) |
|---|---|---|---|
| Kiosk fixo e dedicado | 1.1 | 2.2 | 3.2 |
| Testar no PC sem perder o Omarchy | 1.2 | 2.2 | 3.1 |
| Levar para vários PCs | 1.3 | 2.3 | 3.2 |
| Portátil e atualizável | 1.4 | 2.2 | 3.2 |

---

## Perguntas em aberto
1. Qual é o app? (define a seção 4)
2. O PC será dedicado ao kiosk ou mantém o Omarchy?
3. Precisa de rede, áudio, touch ou persistência de dados?

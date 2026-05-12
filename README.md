# CS2 Skin Server — Docker Edition

Setup automatizado via Docker Compose. Funciona em **ARM64** (Oracle Ampere A1) e **x86_64**.

## Como funciona no ARM64

O container do CS2 roda com `--platform linux/amd64`, usando **QEMU** para emular x86_64 no ARM64.
Com 4 OCPUs e 24 GB RAM do Oracle Ampere A1 o overhead é compensado — funciona bem para 8-16 jogadores.

## Instalação

```bash
git clone https://github.com/SEU_USUARIO/cs2-skin-server.git
cd cs2-skin-server
chmod +x install.sh
./install.sh
```

O script vai perguntar apenas:
- Nome do servidor, mapa, max jogadores
- Senha RCON
- GSLT Token (steamcommunity.com/dev/managegameservers)
- Steam API Key (steamcommunity.com/dev/apikey)
- IP ou domínio do site

⚠️ **Primeiro boot**: O CS2 baixa ~30 GB em background. Acompanhe:
```bash
sudo docker compose logs -f cs2
```

## Serviços Docker

| Container | Descrição | Porta |
|---|---|---|
| cs2_server | CS2 Dedicated + todos os mods | 27015, 27020 |
| cs2_mysql  | Banco de dados (WeaponPaints) | 3306 |
| cs2_webapp | Site de skins (Steam login) | interno |
| cs2_nginx  | Proxy reverso | 80 |

## Comandos úteis

```bash
sudo docker compose logs -f cs2       # logs do servidor CS2
sudo docker compose logs -f webapp    # logs do site
sudo docker compose restart cs2       # reiniciar CS2
sudo docker compose down              # parar tudo
sudo docker compose up -d             # iniciar tudo
```

## Oracle Cloud

Abra as portas no painel:
> Networking → VCN → Security Lists → Ingress Rules
> TCP/UDP 27015 | UDP 27020 | TCP 80

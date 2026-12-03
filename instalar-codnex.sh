#!/data/data/com.termux/files/usr/bin/bash
# Instalador do servidor Codnex para Termux (Android ARM64).
set -Eeuo pipefail
umask 077
pacote='Codnex-Termux-v1.zip'
assinatura='3e6158863283e2bf64a1c1aca5d87844f6a5e941e4f2b5b71e85e8d2e6cfaabc'
falha() { printf 'Codnex: %s\n' "$*" >&2; exit 1; }

printf '\nCodnex | Instalação do servidor local\n\n'
case "$(uname -m)" in aarch64|arm64) ;; *) falha 'Use o Termux em um Android ARM64.' ;; esac
command -v pkg >/dev/null || falha 'Abra o aplicativo Termux para instalar.'
(( $# <= 1 )) || falha 'Use instalar-codnex.sh seguido, se necessário, do caminho do ZIP.'
if [[ -e "$HOME/wuzapi" || -L "$HOME/wuzapi" ]]; then
    [[ -d "$HOME/wuzapi" && ! -L "$HOME/wuzapi" && -f "$HOME/wuzapi/.codnex-termux" ]] ||
        falha 'A pasta ~/wuzapi pertence a outra instalação. Os dados foram preservados. Para uma instalação limpa, use outro perfil Android ou aparelho.'
fi
faltam=()
command -v sha256sum >/dev/null && command -v mktemp >/dev/null && command -v od >/dev/null || faltam+=(coreutils)
command -v unzip >/dev/null || faltam+=(unzip)
command -v curl >/dev/null || faltam+=(curl)
command -v jq >/dev/null || faltam+=(jq)
command -v flock >/dev/null || faltam+=(util-linux)
if (( ${#faltam[@]} )); then
    printf 'Instalando as dependências necessárias…\n'
    pkg install -y "${faltam[@]}" || falha 'O Termux não conseguiu instalar as dependências. Confira a conexão e os repositórios e tente novamente.'
fi
trabalho=$(mktemp -d "$HOME/.codnex-instalar.XXXXXXXX")
limpar() {
    case "$trabalho" in "$HOME"/.codnex-instalar.????????) rm -rf -- "$trabalho" ;; esac
}
trap limpar EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
downloads="$HOME/storage/downloads"
pastas=("$PWD" "$downloads" "$downloads/CODNEX PROJETO COM CODEX" "/sdcard/Download" "/sdcard/Download/CODNEX PROJETO COM CODEX")
shopt -s nullglob
procurar() {
    local pasta arquivo soma
    local -a candidatos=()
    if (( $# )); then
        candidatos=("$1")
    else
        for pasta in "${pastas[@]}"; do
            candidatos+=("$pasta/$pacote" "$pasta"/Codnex-Termux-v1[-\ \(]*.zip)
        done
    fi
    for arquivo in "${candidatos[@]}"; do
        [[ -f "$arquivo" && -r "$arquivo" ]] || continue
        cp -- "$arquivo" "$trabalho/pacote.zip" || continue
        soma=$(sha256sum -- "$trabalho/pacote.zip") || continue
        [[ "$soma" == "$assinatura "* ]] && return 0
    done
    return 1
}
if ! procurar "$@"; then
    if (( $# == 0 )) && ! ls /sdcard/Download >/dev/null 2>&1 && command -v termux-setup-storage >/dev/null; then
        printf 'Permita o acesso do Termux aos downloads quando o Android perguntar.\n'
        termux-setup-storage
        for ((i=0; i<45; i++)); do
            ls /sdcard/Download >/dev/null 2>&1 && break
            sleep 1
        done
    fi
    procurar "$@" || falha "Coloque o $pacote da mesma versão do instalador em Download. O pacote não foi encontrado ou sua soma SHA-256 não confere."
fi
mkdir "$trabalho/conteudo"
unzip -qo "$trabalho/pacote.zip" -d "$trabalho/conteudo" || falha 'Falha ao abrir o ZIP verificado.'
bash "$trabalho/conteudo/instalar-servidor.sh" "$trabalho/conteudo" "$assinatura"

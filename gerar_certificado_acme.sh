#!/bin/bash

# Script alternativo usando acme.sh para gerar certificados SSL
# Mais leve e fácil de usar que o certbot

set -e

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCESSO]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[AVISO]${NC} $1"; }
print_error() { echo -e "${RED}[ERRO]${NC} $1"; }

# Verificar parâmetros
if [ "$#" -lt 2 ]; then
    print_error "Uso: $0 <dominio> <email>"
    echo "Exemplo: $0 exemplo.com.br admin@exemplo.com.br"
    echo ""
    echo "Opções:"
    echo "  --wildcard     Gera certificado wildcard (*.dominio.com)"
    exit 1
fi

DOMAIN=$1
EMAIL=$2
WILDCARD=false
OUTPUT_DIR="$HOME/certificados/$DOMAIN"
PFX_PASSWORD="123456"
ACME_HOME="$HOME/.acme.sh"

# Verificar se quer wildcard
if [ "$3" == "--wildcard" ]; then
    WILDCARD=true
fi

print_info "=== Gerador de Certificado SSL usando acme.sh ==="
echo ""

# Instalar acme.sh se não estiver instalado
if [ ! -d "$ACME_HOME" ]; then
    print_info "Instalando acme.sh..."
    curl https://get.acme.sh | sh -s email=$EMAIL
    source "$HOME/.bashrc" 2>/dev/null || true
fi

# Configurar path do acme.sh
export LE_WORKING_DIR="$ACME_HOME"
ACME_CMD="$ACME_HOME/acme.sh"

if [ ! -f "$ACME_CMD" ]; then
    print_error "acme.sh não foi instalado corretamente."
    exit 1
fi

print_success "acme.sh está pronto!"
echo ""

# Preparar domínios
if [ "$WILDCARD" = true ]; then
    DOMAINS="-d $DOMAIN -d *.$DOMAIN"
    print_info "Gerando certificado wildcard para: $DOMAIN e *.$DOMAIN"
else
    DOMAINS="-d $DOMAIN"
    print_info "Gerando certificado para: $DOMAIN"
fi

echo ""
print_warning "╔══════════════════════════════════════════════════════════╗"
print_warning "║  ATENÇÃO: DESAFIO DNS MANUAL                             ║"
print_warning "╚══════════════════════════════════════════════════════════╝"
echo ""
print_info "Em breve você verá instruções para criar registros TXT no DNS."
print_info "Não feche esta janela durante o processo!"
echo ""
read -p "Pressione ENTER para continuar..."

# Gerar certificado
print_info "Iniciando geração do certificado..."
echo ""

$ACME_CMD --issue $DOMAINS --dns --yes-I-know-dns-manual-mode-enough-go-ahead-please

# Criar diretório de saída
mkdir -p "$OUTPUT_DIR"

# Copiar certificados
print_info "Copiando certificados..."
$ACME_CMD --install-cert -d $DOMAIN \
    --cert-file "$OUTPUT_DIR/cert.pem" \
    --key-file "$OUTPUT_DIR/privkey.pem" \
    --fullchain-file "$OUTPUT_DIR/fullchain.pem" \
    --ca-file "$OUTPUT_DIR/chain.pem"

if [ ! -f "$OUTPUT_DIR/fullchain.pem" ]; then
    print_error "Erro ao copiar certificados."
    exit 1
fi

print_success "Certificados copiados!"
echo ""

# Gerar PFX
print_info "Gerando arquivo PFX..."
openssl pkcs12 -export \
    -out "$OUTPUT_DIR/$DOMAIN.pfx" \
    -inkey "$OUTPUT_DIR/privkey.pem" \
    -in "$OUTPUT_DIR/fullchain.pem" \
    -password pass:$PFX_PASSWORD

if [ $? -eq 0 ]; then
    print_success "Arquivo PFX gerado com sucesso!"
    echo ""
    echo "╔══════════════════════════════════════════════════════════╗"
    echo "║             CERTIFICADOS GERADOS COM SUCESSO             ║"
    echo "╚══════════════════════════════════════════════════════════╝"
    echo ""
    echo "📁 Localização: $OUTPUT_DIR"
    echo ""
    echo "📄 Arquivos disponíveis:"
    echo "   ├── cert.pem      (Certificado)"
    echo "   ├── privkey.pem   (Chave privada)"
    echo "   ├── fullchain.pem (Certificado + Chain)"
    echo "   ├── chain.pem     (Chain intermediário)"
    echo "   └── $DOMAIN.pfx   (Formato PFX/PKCS12)"
    echo ""
    echo "🔐 Senha do PFX: $PFX_PASSWORD"
    echo ""
    echo "📋 Informações do certificado:"
    openssl x509 -in "$OUTPUT_DIR/cert.pem" -noout -subject -issuer -dates | sed 's/^/   /'
    echo ""
    echo "⏰ Validade: 90 dias"
    echo ""
    print_warning "Para renovar, execute: $ACME_CMD --renew -d $DOMAIN"
    echo ""
else
    print_error "Erro ao gerar arquivo PFX."
    exit 1
fi

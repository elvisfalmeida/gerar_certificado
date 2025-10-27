#!/bin/bash

# Script para verificar a validade dos certificados SSL
# Mostra quando cada certificado vai expirar

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[OK]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[AVISO]${NC} $1"; }
print_error() { echo -e "${RED}[ERRO]${NC} $1"; }

CERT_BASE_DIR="$HOME/certificados"

print_info "=== Verificador de Validade de Certificados SSL ==="
echo ""

if [ ! -d "$CERT_BASE_DIR" ]; then
    print_error "Diretório de certificados não encontrado: $CERT_BASE_DIR"
    exit 1
fi

verificar_certificado() {
    local cert_file=$1
    local domain=$2
    
    if [ ! -f "$cert_file" ]; then
        print_error "Certificado não encontrado: $cert_file"
        return 1
    fi
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "🔐 Domínio: $domain"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    # Obter informações do certificado
    local subject=$(openssl x509 -in "$cert_file" -noout -subject 2>/dev/null | sed 's/subject=//')
    local issuer=$(openssl x509 -in "$cert_file" -noout -issuer 2>/dev/null | sed 's/issuer=//')
    local start_date=$(openssl x509 -in "$cert_file" -noout -startdate 2>/dev/null | cut -d= -f2)
    local end_date=$(openssl x509 -in "$cert_file" -noout -enddate 2>/dev/null | cut -d= -f2)
    
    echo "📋 Subject: $subject"
    echo "🏢 Emissor: $issuer"
    echo ""
    echo "📅 Válido de: $start_date"
    echo "📅 Válido até: $end_date"
    echo ""
    
    # Calcular dias até expiração
    local end_epoch=$(date -d "$end_date" +%s 2>/dev/null || date -j -f "%b %d %T %Y %Z" "$end_date" +%s 2>/dev/null)
    local now_epoch=$(date +%s)
    local dias_restantes=$(( ($end_epoch - $now_epoch) / 86400 ))
    
    if [ $dias_restantes -lt 0 ]; then
        print_error "⚠️  CERTIFICADO EXPIRADO há $((-$dias_restantes)) dias!"
    elif [ $dias_restantes -lt 30 ]; then
        print_warning "⚠️  Expira em $dias_restantes dias - RENOVAÇÃO URGENTE!"
    elif [ $dias_restantes -lt 60 ]; then
        print_warning "⚠️  Expira em $dias_restantes dias - Considere renovar em breve"
    else
        print_success "✅ Válido - Expira em $dias_restantes dias"
    fi
    
    # Verificar se há arquivo PFX
    local pfx_file="${cert_file%/*}/$domain.pfx"
    if [ -f "$pfx_file" ]; then
        local pfx_size=$(ls -lh "$pfx_file" | awk '{print $5}')
        echo ""
        echo "📦 PFX disponível: $pfx_file ($pfx_size)"
        echo "🔑 Senha padrão: 123456"
    fi
    
    echo ""
}

# Verificar todos os certificados no diretório
total=0
for domain_dir in "$CERT_BASE_DIR"/*/ ; do
    if [ -d "$domain_dir" ]; then
        domain=$(basename "$domain_dir")
        cert_file="$domain_dir/cert.pem"
        
        if [ -f "$cert_file" ]; then
            verificar_certificado "$cert_file" "$domain"
            ((total++))
        fi
    fi
done

if [ $total -eq 0 ]; then
    print_warning "Nenhum certificado encontrado em $CERT_BASE_DIR"
    echo ""
    print_info "Para gerar um certificado, use:"
    echo "  ./gerar_certificado_ssl.sh seu-dominio.com seu@email.com"
    echo "  ou"
    echo "  ./gerar_certificado_acme.sh seu-dominio.com seu@email.com"
else
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    print_success "Total de certificados verificados: $total"
fi

echo ""

# Verificar também certificados do Certbot se existir
if [ -d "/etc/letsencrypt/live" ]; then
    echo ""
    print_info "Verificando certificados Certbot..."
    echo ""
    
    for cert_dir in /etc/letsencrypt/live/*/; do
        if [ -d "$cert_dir" ]; then
            domain=$(basename "$cert_dir")
            if [ "$domain" != "README" ] && [ -f "$cert_dir/cert.pem" ]; then
                verificar_certificado "$cert_dir/cert.pem" "$domain (Certbot)"
            fi
        fi
    done
fi

# Verificar certificados ACME.sh
if [ -d "$HOME/.acme.sh" ]; then
    echo ""
    print_info "Verificando certificados ACME.sh..."
    echo ""
    
    for cert_dir in "$HOME/.acme.sh"/*/; do
        if [ -d "$cert_dir" ]; then
            domain=$(basename "$cert_dir")
            if [ -f "$cert_dir/cert.pem" ]; then
                verificar_certificado "$cert_dir/cert.pem" "$domain (ACME.sh)"
            fi
        fi
    done
fi

echo ""
print_info "Verificação concluída!"
echo ""
print_info "💡 Dicas:"
echo "  • Renovar antes de 30 dias da expiração"
echo "  • Use ./renovar_certificados.sh para renovar"
echo "  • Configure renovação automática via cron"

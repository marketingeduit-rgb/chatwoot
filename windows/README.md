# Chatwoot no Windows

Este diretório contém um script PowerShell que automatiza o download do código-fonte do Chatwoot para ser usado em ambientes Windows. O objetivo é facilitar a preparação de um ambiente baseado em WSL (Windows Subsystem for Linux), mantendo espaço para personalizações.

## Pré-requisitos

- Windows 10 2004 (build 19041) ou superior, ou Windows 11.
- Acesso à Internet para baixar o código do GitHub.
- PowerShell 5.1 ou PowerShell 7+.
- Permissão para executar scripts (`Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser`).
- (Opcional) WSL instalado (`wsl --install`).

## Uso básico

1. Abra um terminal PowerShell.
2. Navegue até o diretório raiz do repositório, por exemplo:
   ```powershell
   cd C:\caminho\para\chatwoot
   ```
3. Execute o script especificando o caminho relativo ou absoluto:
   ```powershell
   .\windows\setup-chatwoot.ps1
   ```

> 💡 Se você executar `setup-chatwoot.ps1` sem informar o caminho, o PowerShell não encontrará o script (erro `CommandNotFoundException`). Utilize `./windows/setup-chatwoot.ps1` quando estiver na pasta do repositório, ou forneça o caminho completo, por exemplo `C:\caminho\para\chatwoot\windows\setup-chatwoot.ps1`.

Por padrão o script baixa a última versão estável publicada no GitHub e extrai os arquivos para `%USERPROFILE%\chatwoot`.

## Opções avançadas

| Parâmetro | Descrição |
| --------- | --------- |
| `-InstallPath <caminho>` | Define onde o código será copiado. Padrão: `%USERPROFILE%\chatwoot`. |
| `-Branch <ref>` | Faz checkout de um branch ou tag específico (por exemplo `v2.18.2`). |
| `-Edge` | Atalho para baixar o branch `develop` (build de borda). |
| `-CustomizationScript <arquivo.ps1>` | Executa um script PowerShell personalizado após o download, recebendo o parâmetro `-ChatwootPath`. |
| `-Help` | Mostra a ajuda detalhada sem executar nenhuma ação. |

Exemplos:

```powershell
# Baixar a versão estável mais recente
./windows/setup-chatwoot.ps1

# Baixar o branch develop
./windows/setup-chatwoot.ps1 -Edge

# Baixar um branch/tag específico
./windows/setup-chatwoot.ps1 -Branch v2.18.2 -InstallPath D:\Projetos\chatwoot

# Rodar customizações após o download
./windows/setup-chatwoot.ps1 -CustomizationScript ./windows/custom.ps1
```

## Pós-instalação

1. Habilite o WSL (caso ainda não tenha feito):
   ```powershell
   wsl --install
   ```
2. Abra o terminal da distribuição Linux (por exemplo, Ubuntu).
3. Dentro do Linux, navegue até a pasta sincronizada (ex.: `/mnt/c/Users/<usuario>/chatwoot`) e execute:
   ```bash
   bin/setup
   ```
4. Ajuste as variáveis de ambiente e configurações conforme necessário.

Com isso, você terá o código-fonte disponível no Windows, pronto para finalizar a instalação dentro do WSL e aplicar eventuais customizações.

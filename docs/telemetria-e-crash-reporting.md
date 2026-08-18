# Política de telemetria e crash reporting

## Princípios

- Logs locais são desativados em builds `release`.
- Tokens, credenciais, telefone, nome, conteúdo de diário, recados, imagens e outros dados pessoais não podem ser registrados.
- Eventos usam nomes estáveis e somente metadados técnicos mínimos, como código HTTP, tipo de erro, índice e contadores.
- IDs de correlação são aleatórios, temporários e não derivam de identificadores de usuário, aluno, escola ou dispositivo.
- A correlação permanece no contexto local da requisição e não adiciona identificadores a cabeçalhos ou payloads.
- Mensagens e payloads recebidos do servidor nunca são enviados para logs ou exibidos diretamente como erro.

## Crash reporting e consentimento

Nenhum provedor de crash reporting deve ser habilitado por padrão. Uma integração futura só pode ser ativada após consentimento explícito e revogável do responsável pelo dispositivo. A recusa não pode limitar o uso do aplicativo.

Quando houver consentimento, o relatório deve passar pela mesma redação de telemetria e conter apenas:

- nome estável do evento;
- tipo da exceção, sem mensagem e sem stack trace bruto;
- versão do aplicativo e plataforma;
- ID de correlação aleatório;
- metadados técnicos presentes na lista permitida da integração.

É proibido anexar requisições, respostas, cabeçalhos, arquivos, telas, fotos, textos digitados ou identificadores de pessoas. O consentimento deve poder ser revogado nas configurações; após a revogação, novos relatórios deixam de ser enviados. A retenção do provedor deve ser limitada a 30 dias, com acesso restrito à equipe responsável pela manutenção.

## Revisão de integrações

Antes de habilitar um provedor, a mudança deve documentar finalidade, campos enviados, base legal, prazo de retenção, região de armazenamento e procedimento de exclusão. A validação deve incluir testes automatizados de redação e uma inspeção de build `release`.

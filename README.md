# Agenda Online (Flutter)

Frontend mobile em Flutter para consumir o backend Spring Boot (Agenda Escolar Online).

## Endpoints consumidos

- `POST /auth/register`
- `POST /auth/login`
- `GET /api/v1/classrooms`
- `GET /api/v1/classrooms/{id}`
- `POST /api/v1/classrooms`
- `PUT /api/v1/classrooms/{id}`
- `DELETE /api/v1/classrooms/{id}`
- `GET /api/v1/students`
- `GET /api/v1/students/{id}`
- `POST /api/v1/students`
- `DELETE /api/v1/students/{id}`
- `POST /api/v1/diaries`
- `GET /api/v1/diaries/{id}`
- `GET /api/v1/diaries/student/{studentId}?page=0&size=10`

(Admin)

- `GET /api/v1/users`
- `GET /api/v1/users/{id}`
- `PATCH /api/v1/users/{id}/desativar`

## Rodando

Android Emulator: use `http://10.0.2.2:8080` para acessar o host.

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

## Deploy Web

API de producao:

```text
https://agenda-escolar-8do9.onrender.com
```

Build local para web:

```bash
flutter pub get
flutter build web --release --dart-define=API_BASE_URL=https://agenda-escolar-8do9.onrender.com
```

A pasta gerada para publicacao fica em:

```text
build/web
```

### Render Static Site

Use o arquivo `render.yaml` deste projeto ou configure manualmente.

Campo Build Command:

```bash
if [ ! -d "$HOME/flutter" ]; then git clone https://github.com/flutter/flutter.git --depth 1 -b stable "$HOME/flutter"; fi && export PATH="$HOME/flutter/bin:$PATH" && flutter config --enable-web && flutter pub get && flutter build web --release --dart-define=API_BASE_URL=https://agenda-escolar-8do9.onrender.com
```

Campo Publish Directory:

```text
build/web
```

Nao coloque `Publish Directory: build/web` dentro do Build Command.

Adicione um rewrite para SPA:

```text
Source: /*
Destination: /index.html
Action: Rewrite
```

Depois que o Render gerar a URL publica do app, configure essa URL na API:

```env
CORS_ALLOWED_ORIGINS=https://url-do-app.onrender.com
```

## Observacoes

- JWT armazenado com `flutter_secure_storage`.
- Interceptor do `Dio` injeta `Authorization: Bearer <token>` automaticamente.
- Rotas protegidas com `go_router`.
- Estado com `Riverpod`.

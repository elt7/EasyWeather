# EasyWeather Brasil

![EasyWeather](https://res.cloudinary.com/dthljz11q/image/upload/v1702210746/easyweather/kqcnnxrdvtooj2milyi6.png)

EasyWeather é um aplicativo Flutter de clima, originalmente criado por [Tejas Badone](https://github.com/tejasbadone/EasyWeather). Esta adaptação transforma o app em um serviço de previsão para o Brasil, em português (`pt-BR`), que funciona sem chave de API e sem arquivo `.env`.

O visual original foi preservado. A camada de dados combina fontes públicas: Open-Meteo, MET Norway, IBGE, Nominatim, CPTEC/INPE, INMET e a API de qualidade do ar do Open-Meteo.

## Funcionalidades

- Inicialização imediata com o último clima salvo no aparelho, enquanto a atualização segue em segundo plano.
- GPS com `última posição conhecida` e tempo limite para a posição nova.
- Cidades favoritas, persistidas localmente, com troca rápida na tela inicial.
- Previsão hora a hora e dos próximos 7 dias na própria tela inicial, com puxar para atualizar.
- Chance e volume de chuva, índice UV com faixa em português e qualidade do ar.
- Clima atual por GPS ou busca de município brasileiro, com acentos e UF (`Manaus, AM`, `Belém, PA`).
- Sensação térmica, umidade, vento em km/h, mínima/máxima, nascer e pôr do sol.
- Avisos meteorológicos ativos do INMET quando existirem para o município.
- Ícone alinhado ao texto oficial da condição e faixa Máx/Mín coerente com a temperatura atual.
- Fallback automático: se o Open-Meteo falhar, o app consulta o MET Norway.

## Fontes

- [Open-Meteo](https://open-meteo.com/) — previsão principal, sem chave.
- [Open-Meteo Air Quality](https://open-meteo.com/en/docs/air-quality-api) — qualidade do ar, sem chave.
- [MET Norway](https://api.met.no/) — fallback de previsão.
- [IBGE Localidades](https://servicodados.ibge.gov.br/api/docs/localidades) e [Nominatim](https://nominatim.org/) — municípios e geocodificação reversa.
- [INMET](https://portal.inmet.gov.br/) — avisos oficiais e enriquecimento da previsão municipal.
- [CPTEC/INPE](https://servicos.cptec.inpe.br/XML/) — previsão oficial complementar.

Os serviços oficiais e a qualidade do ar entram depois da previsão principal. Se estiverem lentos ou fora do ar, o aplicativo continua com os dados já exibidos.

## Como executar

Não é necessário criar `.env` nem informar `API_KEY`.

```bash
flutter pub get
flutter run
```

## Testes e APK

```bash
flutter analyze
flutter test
flutter build apk --release
```

O workflow `.github/workflows/build-apk.yml` executa análise, testes e gera o APK em pushes, pull requests e disparo manual.

## Licença

Este projeto permanece sob a licença MIT. Consulte o arquivo [LICENSE](LICENSE). O copyright original de 2023, Tejas Badone, foi mantido.

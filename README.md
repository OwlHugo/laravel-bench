# Laravel PHP x Laravel Rust

Teste rápido pra ver, na prática, quanto o [Laravel Rust](https://laravel.com/rust) (beta) ganha do Laravel em PHP num CRUD comum, e se ele consegue fazer o mesmo trabalho com bem menos máquina.

O anúncio oficial fala em **18x mais throughput**. A ideia aqui foi conferir isso num caso mais próximo do dia a dia, com banco de dados no meio.

## O que tem aqui

O mesmo CRUD de posts feito duas vezes, com as mesmas rotas e a mesma validação:

| | Pasta | Stack |
|---|---|---|
| PHP | `php-app/` | Laravel 13, Octane com FrankenPHP, PHP 8.5 |
| Rust | `rust-app/` | Laravel Rust 0.1 (beta), release build |

Rotas (iguais nos dois):

```
GET    /api/posts        últimos 20
POST   /api/posts        cria (title obrigatório, até 255; body obrigatório)
GET    /api/posts/{id}
PUT    /api/posts/{id}
DELETE /api/posts/{id}
```

Os dois usam o mesmo Postgres 17, cada um com seu próprio banco. Cada app roda num container com CPU e memória limitadas pelo Docker.

## Como foi medido

O [k6](https://k6.io) roda `crud.js`: 50 usuários simultâneos por 30 segundos, cada um repetindo o ciclo **cria, lê, edita, lista e apaga**. Ou seja, toda requisição passa pelo banco.

Foram 2 cenários, e cada um rodou 3 vezes. A tabela mostra a mediana das 3 rodadas. Os arquivos brutos estão em `results/`.

1. **Mesma máquina:** os dois com 1 vCPU e 2 GB.
2. **Rust com menos máquina:** Rust com 1 vCPU e 2 GB, PHP com 4 vCPUs, 8 GB e 8 workers.

## Resultado

### 1. Mesma máquina (1 vCPU e 2 GB cada)

| | Requisições/s | Tempo médio | p95 | Memória |
|---|---|---|---|---|
| Rust | **4.056** | 12,3 ms | 25,5 ms | ~20 a 33 MB |
| PHP | 546 | 91,2 ms | 149,5 ms | ~100 a 130 MB |

Rust fez **~7,4x** mais requisições, com tempo de resposta ~7x menor e uns 4x menos memória.

### 2. Rust com 1 vCPU contra PHP com 4 vCPUs

| | Requisições/s | Tempo médio | p95 | Memória |
|---|---|---|---|---|
| Rust (1 vCPU, 2 GB) | **4.360** | 11,4 ms | 22,2 ms | ~25 MB |
| PHP (4 vCPUs, 8 GB) | 1.881 | 26,5 ms | 40,7 ms | ~105 a 135 MB |

Mesmo com um quarto da CPU, o Rust atendeu **~2,3x** mais que o PHP.

Nenhuma requisição falhou em nenhuma rodada.

## Leitura

- Os 18x do anúncio não apareceram, mas aqui todas as requisições passam pelo Postgres, e o banco vira parte do custo. Numa rota sem banco a diferença tende a ser bem maior.
- A parte mais interessante é a economia de máquina: 1 vCPU de Rust segurou mais carga que 4 vCPUs de PHP com Octane.
- Escrever o CRUD foi bem parecido nos dois. Model, migration, validação e rotas seguem o jeito do Laravel, só que em Rust. A diferença é que o compilador cobra mais. Por exemplo, todo formulário validado precisa dizer quem pode enviá-lo (`#[validate(anyone)]`), senão nem compila.

## Limites do teste

- Rodou num MacBook Pro M4 com Docker. O banco divide a máquina com os apps e com o k6, então os números variam entre rodadas (o Rust foi de ~4.000 a ~5.000 req/s). Vale olhar a proporção, não o número exato.
- O PHP rodou do jeito mais rápido que o Laravel oferece (Octane), não com PHP-FPM. Com FPM a diferença seria maior.
- O Laravel Rust ainda é beta (0.1). A API pode mudar.
- O build do Rust demora alguns minutos na primeira vez.

## Como rodar

Precisa de Docker e [k6](https://grafana.com/docs/k6/latest/set-up/install-k6/).

```sh
docker compose up -d --build --wait

# cenário 1: mesma máquina
TAG=mesma-maquina sh bench.sh

# cenário 2: PHP com 4 vCPUs, 8 GB e 8 workers
PHP_CPUS=4 PHP_MEM=8g PHP_WORKERS=8 docker compose up -d --wait --no-deps php
TAG=php-4cpu sh bench.sh
```

Dá pra mudar a carga com `VUS=100 DUR=60s`. Os limites de cada app ficam em `RUST_CPUS`, `RUST_MEM`, `PHP_CPUS`, `PHP_MEM` e `PHP_WORKERS`.

O código do CRUD fica em:

- PHP: `php-app/app/Http/Controllers/PostController.php`, `php-app/app/Models/Post.php`, `php-app/routes/api.php`
- Rust: `rust-app/src/http/handlers/posts.rs`, `rust-app/src/models/post.rs`, `rust-app/src/routes/api.rs`

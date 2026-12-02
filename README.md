# Laravel PHP x Laravel Rust x Laravel Go

Teste rápido pra ver, na prática, quanto o [Laravel Rust](https://laravel.com/rust) e o [Laravel Go](https://laravel.com/go) (os dois em beta) ganham do Laravel em PHP num CRUD comum, e se eles conseguem fazer o mesmo trabalho com bem menos máquina.

O anúncio do Laravel Rust fala em **18x mais throughput**. A ideia aqui foi conferir isso num caso mais próximo do dia a dia, com banco de dados no meio, e colocar o Laravel Go na mesma régua.

## O que tem aqui

O mesmo CRUD de posts feito três vezes, com as mesmas rotas e a mesma validação:

| | Pasta | Stack |
|---|---|---|
| PHP | `php-app/` | Laravel 13, Octane com FrankenPHP, PHP 8.5 |
| Rust | `rust-app/` | Laravel Rust 0.1 (beta), release build |
| Go | `go-app/` | Laravel Go 0.1 (beta), Go 1.27 |

Rotas (iguais nos três):

```
GET    /api/posts        últimos 20
POST   /api/posts        cria (title obrigatório, até 255; body obrigatório)
GET    /api/posts/{id}
PUT    /api/posts/{id}
DELETE /api/posts/{id}
```

Os três usam o mesmo Postgres 17, cada um com seu próprio banco. Cada app roda num container com CPU e memória limitadas pelo Docker.

## Como foi medido

O [k6](https://k6.io) roda `crud.js`: 50 usuários simultâneos por 30 segundos, cada um repetindo o ciclo **cria, lê, edita, lista e apaga**. Ou seja, toda requisição passa pelo banco.

Foram 2 cenários, e cada um rodou 3 vezes. A tabela mostra a mediana das 3 rodadas. Os arquivos brutos estão em `results/`.

1. **Mesma máquina:** os três com 1 vCPU e 2 GB.
2. **Rust e Go com menos máquina:** Rust e Go com 1 vCPU e 2 GB, PHP com 4 vCPUs, 8 GB e 8 workers.

## Resultado

### 1. Mesma máquina (1 vCPU e 2 GB cada)

| | Requisições/s | Tempo médio | p95 | Memória |
|---|---|---|---|---|
| Go | **4.505** | 11,0 ms | 29,5 ms | ~15 a 21 MB |
| Rust | 4.203 | 11,8 ms | 26,2 ms | ~25 a 35 MB |
| PHP | 567 | 87,8 ms | 142,4 ms | ~90 a 110 MB |

Go e Rust ficaram praticamente empatados, uns **8x** acima do PHP. A diferença entre os dois é menor que a variação entre rodadas (Go foi de 3.558 a 4.906 req/s, Rust de 3.860 a 4.680).

### 2. Rust e Go com 1 vCPU contra PHP com 4 vCPUs

| | Requisições/s | Tempo médio | p95 | Memória |
|---|---|---|---|---|
| Rust (1 vCPU, 2 GB) | **4.802** | 10,3 ms | 19,5 ms | ~25 MB |
| Go (1 vCPU, 2 GB) | 3.737 | 13,3 ms | 37,2 ms | ~15 a 21 MB |
| PHP (4 vCPUs, 8 GB) | 1.568 | 31,8 ms | 49,1 ms | ~105 MB |

Com um quarto da CPU, o Rust atendeu **~3x** e o Go **~2,4x** mais que o PHP.

Nenhuma requisição falhou em nenhuma rodada.

## Leitura

- Os 18x do anúncio não apareceram, mas aqui todas as requisições passam pelo Postgres, e o banco vira parte do custo. Numa rota sem banco a diferença tende a ser bem maior.
- Go e Rust entregam quase a mesma vazão. O Rust tem a cauda mais curta (p95 e p99 menores e mais estáveis); o Go usa menos memória e compila bem mais rápido.
- A parte mais interessante é a economia de máquina: 1 vCPU de Go ou de Rust segurou mais carga que 4 vCPUs de PHP com Octane.
- Escrever o CRUD foi bem parecido nos três. Model, migration, validação e rotas seguem o jeito do Laravel. No Rust o compilador cobra mais (todo formulário validado precisa dizer quem pode enviá-lo, `#[validate(anyone)]`). No Go o model é uma struct simples e as regras ficam num método `Rules()` que aponta para os campos, então errar o nome de um campo não compila.

## Limites do teste

- Rodou num MacBook Pro M4 com Docker. O banco divide a máquina com os apps e com o k6, então os números variam entre rodadas. Vale olhar a proporção, não o número exato.
- O PHP rodou do jeito mais rápido que o Laravel oferece (Octane), não com PHP-FPM. Com FPM a diferença seria maior.
- Laravel Rust e Laravel Go ainda são beta (0.1). A API pode mudar.
- O build do Rust demora alguns minutos na primeira vez. O do Go, uns 2 minutos (quase tudo download de dependências).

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

Dá pra mudar a carga com `VUS=100 DUR=60s` e escolher quais apps rodam com `APPS="go:8003 rust:8001"`. Os limites de cada app ficam em `RUST_CPUS`, `RUST_MEM`, `GO_CPUS`, `GO_MEM`, `PHP_CPUS`, `PHP_MEM` e `PHP_WORKERS`.

O código do CRUD fica em:

- PHP: `php-app/app/Http/Controllers/PostController.php`, `php-app/app/Models/Post.php`, `php-app/routes/api.php`
- Rust: `rust-app/src/http/handlers/posts.rs`, `rust-app/src/models/post.rs`, `rust-app/src/routes/api.rs`
- Go: `go-app/handlers/posts/posts.go`, `go-app/models/post.go`, `go-app/routes/api.go`

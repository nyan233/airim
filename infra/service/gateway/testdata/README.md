# Gateway 跨机压测

[echo](echo/main.go) 是只用于隔离测试的下游服务。它通过 AirIM RPC 注册一个需要 IM 登录的 `bench/Echo`，检查网关传入的签名身份、用户主键、限流主体和直接调用方，然后回送一个 `wrapperspb.StringValue`。该路由没有加入正式服务表或部署清单。不要连接已有环境的目录、会话库或业务数据。

[load](load/main.go) 在另一台机器上运行。每个 HTTP/1.1 长连接对应独立会话，请求体包含八位用户编号和递增序号。每次请求都检查 HTTP 200、请求 ID、禁止缓存的响应头、连接复用和完整响应字节。未通过检查的请求不计入吞吐，失败时不补连接、不自动重试。

## 准备隔离实例

1. 在 Linux 上准备独立目录和空的 Valkey。将进程的文件描述符上限调到大于目标连接数，确保客户端可用的源地址和端口组合充足。只允许压测客户端访问测试用 HTTP 端口，其他监听仅供本机服务互访。
2. 在压测目录写入独立的 `services.json`。示例端口可以替换。

```json
[
  {"service":"metakv","ports":[{"kind":"rpc","port":39736}]},
  {"service":"gateway","ports":[{"kind":"rpc","port":39735},{"kind":"http","port":39733}]},
  {"service":"bench","ports":[{"kind":"rpc","port":39737}]}
]
```

3. 在对应代码版本的仓库根目录编译。可用 Windows 交叉编译 Linux 服务。在两个版本之间只替换 gateway，一直使用同一份 metakv、echo、Valkey 和负载端。

```powershell
go -C infra build -trimpath -buildvcs=false -o ../load.exe ./service/gateway/testdata/load
$env:GOOS = 'linux'
$env:GOARCH = 'amd64'
$env:CGO_ENABLED = '0'
go -C infra build -trimpath -buildvcs=false -o ../metakv ./service/metakv
go -C infra build -trimpath -buildvcs=false -o ../echo ./service/gateway/testdata/echo
go -C infra build -trimpath -buildvcs=false -o ../gateway ./service/gateway
```

4. Linux 服务在压测目录启动。各服务共用一个随机生成的临时 `AIRIM_RPC_IDENTITY_KEY`，至少 32 字节，请通过进程环境提供。设置 `AIRIM_METAKV_HOST` 和 `AIRIM_BENCH_HOST` 为回环地址。`AIRIM_GATEWAY_HOST` 填 gateway 实际监听地址，`AIRIM_GATEWAY_RPC_ADDRS` 填对应 RPC 地址及端口。gateway 的 `AIRIM_BIND_HOST` 设为测试网卡地址，另两个服务绑定回环地址。`AIRIM_GATEWAY_VALKEY_ADDR` 和 `AIRIM_SESSION_VALKEY_ADDR` 指向同一个隔离实例。`AIRIM_GATEWAY_METHODS` 限定为 `bench/Echo`。
5. 启动 metakv、gateway 和 echo。运行一次 `./echo -seed 100000 -out sessions` 签发有效期一小时的临时会话，文件由当前用户独占。等待目录注册和节点发现完成。Windows 通过 SSH 将文件直接送进客户端标准输入。不要把会话输出到日志。

## 施压和核验

在 Windows PowerShell 中把服务器、网卡和源地址替换成测试环境的值。默认动态端口可能不足，用 `-sources` 指定本机已经拥有的多个 IP。地址按连接号轮换，每个地址从 `-first-port` 开始依次使用端口。3 个 IP 承载 100,000 条连接时需要每个 IP 至少 33,334 个可用端口。IPv6 链路本地目标使用 `[地址%网卡名称]:端口`。

```powershell
ssh -T $server "cat $sessionFile" | .\load.exe -addr $target -sources $sourceIPs -first-port 16000 -n 100000 -workers 256 -warm 15s -duration 30s -sizes 256,8192
```

- `ramp` 先打开并验证前 2/3 的连接。`connect` 再访问这批连接，接着补齐余下的连接。这样在 Windows 端显式绑定大量端口时，较早打开的连接也能得到使用。两阶段均计入准备时间。
- 每档先 `warm`，再 `measure`。每个 worker 循环访问互不重叠的一组连接，收到完整响应才发下一条。同一时刻最多有 `workers` 个未完成请求。用 Linux 的 `ss -Hnt state established 'sport = :39733' | wc -l` 在预热期独立检查存量。
- 标准输出每行一个 JSON 对象。正式窗口要求 `Covered == Connections`、`Failed == 0`，并核对进程退出码。延迟从开始构造请求到读完并核验响应。停止发起请求后等待已发出的请求返回，实际秒数包含收尾。分位数按成功样本的最近秩计算，`MiBPerSec` 只统计双向 JSON 正文。建连和预热数据单独报告。
- 比较两种实现时使用相同机型、依赖、网络、日志级别和负载参数。按 A、B、B、A 的顺序轮换，重启 gateway 并重建全部连接。每轮确认旧连接已释放。客户端在计时结束后关闭套接字并设零 linger，使下一轮可复用源端口。
- 测试结束后关闭独立进程，移除临时会话、密钥、隔离库和仅为本次测试设置的网络规则。

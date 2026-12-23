# cronjob 使用与接入

`cronjob` 为多副本服务提供分钟级调度。管理员创建计划后，每次运行都有独立编号、参数快照和分片明细。**默认启用三个维护计划**，均按 UTC 调度。`message.expire_streams` 每天零点执行，`storage.expire_uploads` 每 6 小时执行，`media.recover_uploads` 每 5 分钟执行。重启保留管理员修改和归档状态。调度规则和现有任务盘点见 [cronjob 设计](../../cronjob.md)。

## 用探针试跑

1. 依照[部署说明](../../deploy/README.md)启动 PostgreSQL、metakv、cronjob 及管理台依赖。Compose 默认一个 cronjob 副本，Swarm 默认两个。RPC 端口从 [services.json](../../../services.json) 读取，当前为 `5167`。
2. 打开管理台「系统运维 → 定时任务 → 新建任务」。选择 `cronjob.probe`，填写任务标识 `daily-check`、表达式 `* * * * *`、时区 `Asia/Shanghai`、执行器数量 `3` 和参数 `{"label":"daily"}`。检查预览的五个计划点，先保持暂停，填入原因并保存。
3. 选择「运行一次」，临时将参数改为 `{"label":"once"}`，填写原因并确认。详情先显示等待派发或执行中，完成后应有 3 个成功分片。探针只验证 RPC 通路，不修改业务数据。返回列表可确认任务仍暂停、默认参数未变。
4. 从「编辑」启用自动调度，查看下一个整分钟的计划记录。试跑结束后可暂停或归档。归档保留历史，原 `job_key` 不再复用。

后台需要 `admin.cronjob.read`，配置管理另需 `admin.cronjob.write`，手动运行和核对未知结果另需 `admin.cronjob.run`。操作由 [admin](../../../service/admin/README.md#定时任务) 校验会话和权限并记录审计。执行参数、操作原因和结果摘要会被保存，请勿填写密码或令牌。

## 接入一个业务类型

首版由发布时的[类型目录](executor.go)约束可执行的操作。增加同一类型的计划、修改参数和启停都在后台完成。增加全新类型需要发布目标服务和 cronjob。

1. 在目标服务的 `api.proto` 中导入 `infra/cronjob/api.proto`，在现有服务内加入下面的内部方法。按 [service-gen](../../README.md#service-gen) 的流程重新生成目标服务绑定。复用 [ExecuteRequest 和 ExecuteResponse](../../../pb/infra/cronjob/api.proto)。
2. 在目标服务中实现 `ExecuteCronJob`，用 [client.Execute](client/executor.go) 校验调用方、分片边界与截止时间，传递 context，生成带实际起止时间的回执。处理函数自行校验任务类型、参数和分片上限，调用服务自己的业务逻辑。
3. 在 `catalog` 中登记稳定的 `job_type`、所属服务名、参数校验函数、示例参数、`MaxExecutors` 和 `RetrySafe`。不支持分片的类型将上限设为 1。只有能够安全重放同一分片时才能开启 `RetrySafe`。
4. 先发布目标服务，再发布所有 cronjob 副本。确认类型在管理台可见后先手动试跑。停用类型前应先归档相关计划并确认所有已受理的运行都已结束。

```proto
rpc ExecuteCronJob(airim.infra.cronjob.ExecuteRequest)
    returns (airim.infra.cronjob.ExecuteResponse) {
  option (airim.visibility) = METHOD_VISIBILITY_INTERNAL;
  option (airim.impl_file) = "cronjob.go";
}
```

Go 示例中 `cronjob` 和 `cronpb` 分别指 `github.com/nyan233/airim/infra/service/cronjob/client` 及其 `pb` 子包。`s.processShard` 由任务所属服务实现，签名为 `func(context.Context, *cronpb.ExecuteRequest) (string, error)`。

```go
func (s *Server) ExecuteCronJob(ctx context.Context, req *cronpb.ExecuteRequest) (*cronpb.ExecuteResponse, error) {
    return cronjob.Execute(ctx, ServiceName, req, s.processShard)
}
```

- 每轮拆为 `executor_count` 个逻辑分片。处理索引为 `executor_index` 的一份数据，例如对稳定的正整数主键取模。实例少时会分批执行。分片数量与服务副本数可以不同。
- 用 `(run_id, executor_index)` 在业务事务中去重。`attempt` 仅表示尝试次数。超时或切主无法证明业务事务是否提交，不保证业务副作用恰好发生一次。
- 返回适合管理台展示的简短结果。业务错误沿用服务 PB 错误码和 `rpc.RemoteError`。未知结果到达重试上限后会阻止同一任务继续运行，需要管理员核对业务结果。
- `cronjob` 只负责调度。需要秒级单主任务时，在业务服务中直接使用 [master 和进程内定时器](../../master.md#接入示例)。

## 运行与排查

主调度器每秒检查已到期计划和待派发分片，最多有 16 个分片 RPC 在途。同一轮在同一目标节点上一次派发一个分片。最小计划周期为 1 分钟。`timeout_seconds` 对每次分片尝试生效，排队、重试和切换主节点会延长整轮时间。

- **持续等待派发**。检查 metakv 租约 `master/v1/cronjob/scheduler`、服务发现、执行器就绪状态和数据库连接。metakv 中断会影响选主和续租。恢复备份时须保持租约版本与数据库任期连续。
- **已跳过**。查看记录中关联的未结束运行。调度中断期间错过多个计划点时合并到最近一次，不逐次补跑。
- **待核对**。先按分片的请求 ID 和幂等标识查询所属服务，再由管理员填写依据并确认结果。原始尝试记录仍保留。
- **历史容量**。首版不自动清理执行记录。上线时按任务数量、频率和分片数评估 PostgreSQL 容量。

## 验证

在仓库根目录运行常规测试。进程测试仅在配置了独立的测试 PostgreSQL 后开启。测试账号需能在 `database` 和 `message` 两个库中创建临时 schema，连接参数见 [database](../../database/README.md)。

```sh
go -C infra test -race ./master ./service/cronjob/...
go -C service/admin test ./...
npm --prefix service/adminweb run build
npm --prefix service/adminweb test

AIRIM_TEST_POSTGRES=1 AIRIM_CRONJOB_INTEGRATION=1 \
  go -C infra test -race -count=1 -v ./service/cronjob
```

[进程测试](process_test.go)启动 metakv 和两个独立 cronjob 进程，验证备用副本受理请求、跨节点分片、计划触发和终止主进程后的接管。[管理链路测试](../../../service/admin/cronjob_integration_test.go)由 Compose 的管理员集成用例调用。

# sing-box-merlin-core

为华硕梅林官改 / koolshare 固件重新编译的 **sing-box ARM64 静态核心**。

本仓库不含任何 sing-box 源码改动，只提供构建脚本和自动发布流水线。
源码直接从 Go module proxy 取 [SagerNet/sing-box](https://github.com/SagerNet/sing-box)
官方发布的同名 tag，差别**只有构建参数**。

## 为什么需要它

SagerNet 官方 Release 的通用 ARM64 二进制是动态链接的，依赖
`/lib/ld-linux-aarch64.so.1`。梅林固件没有这个 ELF 解释器，二进制拷到路由器上
执行会直接报 `not found`。

本仓库用 `CGO_ENABLED=0` 静态构建，并带上梅林场景实际用到的功能标签：

```
with_gvisor,with_grpc,with_clash_api,with_quic,with_utls,badlinkname,tfogo_checklinkname0
```

`with_gvisor` 是必需的——梅林内核没有 nftables，TUN 只能用 gVisor 栈。

## 发布内容

每个 Release 对应一个上游 sing-box 版本，tag 为 `v<上游版本>`：

- `sing-box-<版本>-merlin-linux-arm64.tar.gz`
- `sing-box-<版本>-merlin-linux-arm64.tar.gz.sha256`

`Sync and release core` 工作流每 6 小时检查一次上游最新版（含 beta），
有新版本且尚未发布时自动构建。也可在 Actions 页面手动指定版本或强制重建。

## 发布前的验证

构建产物在 QEMU 下逐项检查，全部通过才发布：

- `file` 输出必须是 `ARM aarch64` 且 **statically linked**
- `sing-box version` 的版本号与目标一致
- `CGO: disabled`
- 功能标签齐全（`with_gvisor` / `with_clash_api` / `with_quic` / `with_utls` / `with_grpc`）
- `sing-box check` 能解析并校验一份配置

前两项正是这个仓库存在的理由，静态链接一旦退化，路由器上会直接无法执行。

## 本地构建

```sh
SBM_CORE_VERSION=1.14.0-beta.4 ./build-core.sh
# 产物：dist/sing-box-1.14.0-beta.4-merlin-arm64/sing-box
```

## 使用方

[singbox-merlin](https://github.com/wildalley/singbox-merlin) 插件的“更新内核”
按钮和 Zashboard 后端页的 `POST /upgrade` 下载的就是这里的资产，下载后会校验
SHA256、执行配置检查并尝试启动，失败自动回滚旧核心。

## 许可

构建脚本按 MIT 提供。产出的二进制版权与许可归
[SagerNet/sing-box](https://github.com/SagerNet/sing-box) 所有，遵循其原始许可证。

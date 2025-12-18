# Scalar Parimutuel Prediction Market (Core Kernel)

## bucket approximation

- decay factor 越接近 1, 衰减曲线越平缓，为了缓解相邻桶的收益相似，可以考虑降低 decay factor。
- market 数据结构中使用 vector 来存储桶，不适合存在大量的桶，设计使用 u8 来存储桶对应的幂指数（max 255）可以使得上限不会太高导致 resolve market 计算复杂度太高
- decay factor 适当降低也可以缓解桶的数量需求，当 decay factor 为 0.7 时，120 的幂已经是 10^-19 数量级，对于 weight 使用 10^18 作为小数空间来说已经是 0, 所以 255 的分桶已经够用

## fixed point math choice

使用 u128 存储固定精度，10^18 作为小数空间, 对于使用代币（不会用到 10^18 在 sui 上）作为分子的计算来说已经足够

## rounding / dust

total fp score 使用 round up，user_stake_fp 则不实用 round up 策略可以防止计算截断误差导致的分配不准

## invariants enforced

max bucket size 解释同上
decay factor 对于同一个市场来说可以固定，（其实也可以不固定，不同的衰减因子对应不同的玩法？所以这里的 weight 实现将 decay factor 作为一个输入

## potential problems

用户使用 prediction，一个精准的预测值作为下注点，但是合约使用分桶的方式使得预测值分布在离散的桶中，会存在用户 prediction 落在 a 桶右边缘，但实际 outcome 正好落在 a+1 桶的左侧边缘, 从 prediction 来看，用户可能预测比较精准，但是没有得到更好的回报。

从产品的角度可以做成预测桶

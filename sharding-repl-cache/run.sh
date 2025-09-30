#!/bin/bash

# 1. Поднимаем сервисы:
docker compose up -d

# 2. Инициализируем конфиг-сервер:
docker compose exec -T configSrv mongosh --port 17017 --quiet <<EOF
rs.initiate({
    _id: "config_server",
    configsvr: true,
    members: [{ _id: 0, host: "configSrv:17017" }]
})
EOF

# 3. Инициализируем реплика-сеты по 3 узла:
docker compose exec -T shard1-1 mongosh --port 17018 --quiet <<EOF
rs.initiate({
    _id: "shard1",
    members: [
        { _id: 0, host: "shard1-1:17018" },
        { _id: 1, host: "shard1-2:17118" },
        { _id: 2, host: "shard1-3:17218" }
    ]
})
EOF

docker compose exec -T shard2-1 mongosh --port 17019 --quiet <<EOF
rs.initiate({
    _id: "shard2",
    members: [
        { _id: 0, host: "shard2-1:17019" },
        { _id: 1, host: "shard2-2:17119" },
        { _id: 2, host: "shard2-3:17219" }
    ]
})
EOF

# 4. Добавляем шарды в кластер через роутер:
docker compose exec -T mongos_router mongosh --port 17020 --quiet <<EOF
sh.addShard("shard1/shard1-1:17018,shard1-2:17118,shard1-3:17218")
sh.addShard("shard2/shard2-1:17019,shard2-2:17119,shard2-3:17219")
EOF

# 5. Проверяем статус шардирования:
docker compose exec -T mongos_router mongosh --port 17020 --quiet <<EOF
sh.status()
EOF

# 6. Выполняем инициализацию базы данных
docker compose exec -T mongos_router mongosh --port 17020 <<EOF
use somedb
db.createCollection("helloDoc")
sh.enableSharding("somedb")

// Хеш-шардирование для равномерного распределения
sh.shardCollection("somedb.helloDoc", {age: "hashed"})

// Вставляем данные
for(var i = 0; i < 1000; i++) {
    db.helloDoc.insertOne({
        age: Math.floor(Math.random() * 100),
        name: "user" + i
    })
}

// Проверяем распределение данных
db.helloDoc.getShardDistribution()
EOF

echo "Проверяем статус Redis:"
docker compose exec -T redis-master redis-cli info replication
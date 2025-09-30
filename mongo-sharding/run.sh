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

# 3. Инициализируем шарды:
docker compose exec -T shard1 mongosh --port 17018 --quiet <<EOF
rs.initiate({
    _id: "shard1",
    members: [{ _id: 0, host: "shard1:17018" }]
})
EOF

docker compose exec -T shard2 mongosh --port 17019 --quiet <<EOF
rs.initiate({
    _id: "shard2",
    members: [{ _id: 0, host: "shard2:17019" }]
})
EOF

# 4. Добавляем шарды в кластер через роутер:
docker compose exec -T mongos_router mongosh --port 17020 --quiet <<EOF
sh.addShard("shard1/shard1:17018")
sh.addShard("shard2/shard2:17019")
EOF

# 5. Проверяем статус шардирования:
docker compose exec -T mongos_router mongosh --port 17020 --quiet <<EOF
sh.status()
EOF

# 6. Инициализируем базу данных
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
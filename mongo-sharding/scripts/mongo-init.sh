#!/bin/bash

###
# Инициализируем бд
###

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


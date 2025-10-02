Для инициализации шардирования MongoDB можно:
+ запустить скрипт `run.sh`
+ либо выполнить перечисленные далее команды вручную

1. Поднимаем сервисы:
```shell
docker compose up -d
```

2. Инициализируем конфиг-сервер:
```shell
docker compose exec configSrv mongosh --port 17017 --quiet

> rs.initiate({
    _id: "config_server",
    configsvr: true,
    members: [{ _id: 0, host: "configSrv:17017" }]
})
> exit(); 
```

3. Инициализируем шарды:
```shell
docker compose exec shard1 mongosh --port 17018 --quiet

> rs.initiate({
    _id: "shard1",
    members: [{ _id: 0, host: "shard1:17018" }]
})
> exit(); 

docker compose exec shard2 mongosh --port 17019 --quiet

> rs.initiate({
    _id: "shard2",
    members: [{ _id: 0, host: "shard2:17019" }]
})
> exit(); 
```

4. Добавляем шарды в кластер через роутер:
```shell
docker compose exec mongos_router mongosh --port 17020 --quiet

> sh.addShard("shard1/shard1:17018")
> sh.addShard("shard2/shard2:17019")
> exit(); 
```

5. Проверяем статус шардирования:
```shell
docker compose exec mongos_router mongosh --port 17020 --quiet
> sh.status()
> exit(); 
```

6. Инициализируем базу данных (скрипт `mongo-init.sh` модифицирован для работы с шардированием):

```shell
./scripts/mongo-init.sh
```
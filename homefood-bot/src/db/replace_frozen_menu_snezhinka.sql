-- Replace the test frozen catalog while retaining old rows for order history.
-- Prices follow the agreed menu: soups 9,000 KRW, mains 10,000 KRW.
DO $migration$
DECLARE
  incoming JSONB := $json$[
    {"category":"first","name":"Борщ домашний","price":9000,"file":"borsh.jpg","sort":1},
    {"category":"first","name":"Харчо","price":9000,"file":"harcho.jpg","sort":2},
    {"category":"first","name":"Шурпа","price":9000,"file":"shurpa.jpg","sort":3},
    {"category":"first","name":"Солянка","price":9000,"file":"solyanka.jpg","sort":4},
    {"category":"second","name":"Бефстроганов","price":10000,"file":"befstroganov.jpg","sort":1},
    {"category":"second","name":"Бешбармак","price":10000,"file":"beshbarmak.jpg","sort":2},
    {"category":"second","name":"Блинчики с мясом","price":10000,"file":"blinchiki_myaso.jpg","sort":3},
    {"category":"second","name":"Блинчики с творогом","price":10000,"file":"blinchiki_tvorog.jpg","sort":4},
    {"category":"second","name":"Паста Болоньезе","price":10000,"file":"bolonez.jpg","sort":5},
    {"category":"second","name":"Гуляш","price":10000,"file":"gylyash.jpg","sort":6},
    {"category":"second","name":"Хинкали","price":10000,"file":"hinkali.jpg","sort":7},
    {"category":"second","name":"Котлеты говяжьи","price":10000,"file":"kotleti_govyadina.jpg","sort":8},
    {"category":"second","name":"Котлеты куриные","price":10000,"file":"kotleti_kyriza.jpg","sort":9},
    {"category":"second","name":"Котлеты свиные","price":10000,"file":"kotleti_svinina.jpg","sort":10},
    {"category":"second","name":"Лагман","price":10000,"file":"lagman.jpg","sort":11},
    {"category":"second","name":"Манты","price":10000,"file":"manti.jpg","sort":12},
    {"category":"second","name":"Пельмени","price":10000,"file":"pelmeni.jpg","sort":13},
    {"category":"second","name":"Самса","price":10000,"file":"samsa.jpg","sort":14},
    {"category":"second","name":"Сырники","price":10000,"file":"sirniki.jpg","sort":15},
    {"category":"second","name":"Тефтели","price":10000,"file":"tefteli.jpg","sort":16},
    {"category":"second","name":"Вареники","price":10000,"file":"vareniki.jpg","sort":17},
    {"category":"second","name":"Запеканка","price":10000,"file":"zapekanka.jpg","sort":18}
  ]$json$;
BEGIN
  UPDATE menu_items AS item
  SET is_active = FALSE
  FROM categories AS category
  JOIN catalog_types AS catalog ON catalog.id = category.catalog_type_id
  WHERE item.category_id = category.id
    AND catalog.slug = 'frozen';

  UPDATE menu_items AS item
  SET
    name = entry.name,
    price = entry.price,
    image_url = 'frozen2/' || entry.file,
    is_active = TRUE,
    sort_order = entry.sort
  FROM categories AS category
  JOIN catalog_types AS catalog ON catalog.id = category.catalog_type_id
  CROSS JOIN LATERAL jsonb_to_recordset(incoming) AS entry(
    category TEXT, name TEXT, price INTEGER, file TEXT, sort INTEGER
  )
  WHERE item.category_id = category.id
    AND catalog.slug = 'frozen'
    AND category.slug = entry.category
    AND item.image_url = 'frozen2/' || entry.file;

  INSERT INTO menu_items (category_id, name, price, image_url, is_active, sort_order)
  SELECT
    category.id,
    entry.name,
    entry.price,
    'frozen2/' || entry.file,
    TRUE,
    entry.sort
  FROM categories AS category
  JOIN catalog_types AS catalog ON catalog.id = category.catalog_type_id
  CROSS JOIN LATERAL jsonb_to_recordset(incoming) AS entry(
    category TEXT, name TEXT, price INTEGER, file TEXT, sort INTEGER
  )
  WHERE catalog.slug = 'frozen'
    AND category.slug = entry.category
    AND NOT EXISTS (
      SELECT 1
      FROM menu_items AS existing
      WHERE existing.category_id = category.id
        AND existing.image_url = 'frozen2/' || entry.file
    );
END $migration$;

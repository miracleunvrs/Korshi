-- Synthetic showcase for the local "Солнечный" project from seed.sql and diploma.sql.
DO $showcase$
DECLARE
  demo_complex constant uuid := '11111111-1111-1111-1111-111111111111';
  demo_building constant uuid := '22222222-2222-2222-2222-222222222221';
  demo_chat constant uuid := '55555555-5555-5555-5555-555555555551';
  demo_resident constant uuid := 'eeeeeeee-eeee-4eee-8eee-000000000001';
  demo_owner constant uuid := 'eeeeeeee-eeee-4eee-8eee-000000000002';
  demo_admin constant uuid := 'eeeeeeee-eeee-4eee-8eee-000000000005';
  demo_poll constant uuid := 'd3a00000-0000-4000-8000-000000000031';
  demo_finance constant uuid := 'd3a00000-0000-4000-8000-000000000071';
BEGIN
  IF NOT EXISTS (SELECT FROM complexes WHERE id = demo_complex AND name = 'Солнечный')
     OR NOT EXISTS (SELECT FROM auth.users WHERE id = demo_admin AND email = 'admin@korshi.test') THEN
    RAISE EXCEPTION 'Load the local seed and diploma fixtures before showcase.sql';
  END IF;

  INSERT INTO posts (id, author_id, complex_id, type, title, content, is_official, created_at)
  SELECT md5('korshi-showcase/post/' || item.slug)::uuid, item.author_id, demo_complex,
    item.kind::post_type, item.title, item.content, item.is_official, now() - item.age
  FROM (VALUES
    ('courtyard', demo_resident, 'post', 'Весна во дворе', 'У клумбы у первого подъезда появились новые тюльпаны. Спасибо соседям, которые помогли с посадкой!', false, interval '2 hours'),
    ('meeting', demo_admin, 'announcement', 'Встреча жителей в субботу', 'В 11:00 встречаемся у детской площадки. Обсудим озеленение и место для велопарковки.', false, interval '4 hours'),
    ('bike', demo_owner, 'service', 'Настройка велосипедов', 'Могу помочь настроить тормоза, накачать шины и проверить цепь. Напишите в чате дома.', false, interval '6 hours'),
    ('plants', demo_resident, 'help_request', 'Кто поможет полить цветы?', 'Нужна помощь с поливом общей клумбы в воскресенье утром. Инвентарь есть.', false, interval '8 hours'),
    ('poll', demo_owner, 'poll', 'Когда удобнее устроить субботник?', 'Выберите время, в которое вам будет удобно присоединиться.', false, interval '10 hours'),
    ('lights', demo_resident, 'initiative', 'Освещение дорожки к подъезду', 'Предлагаем добавить два светильника вдоль дорожки рядом с площадкой.', false, interval '1 day'),
    ('cleaning', demo_admin, 'official_news', 'График уборки на эту неделю', 'В среду моем лестничные клетки первого дома, в пятницу — второго.', true, interval '2 days'),
    ('official-poll', demo_admin, 'official_poll', 'Где разместить велопарковку?', 'Учебный опрос ОСИ о выборе места для стоек.', true, interval '2 days'),
    ('fundraiser', demo_admin, 'fundraiser', 'Новые скамейки во дворе', 'Учебный сбор на две скамейки у детской площадки. Оплата отключена.', true, interval '3 days')
  ) AS item(slug, author_id, kind, title, content, is_official, age)
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO polls (id, post_id, ends_at)
  VALUES (demo_poll, md5('korshi-showcase/post/poll')::uuid, now() + interval '5 days'),
    ('d3a00000-0000-4000-8000-000000000037', md5('korshi-showcase/post/official-poll')::uuid, now() + interval '7 days')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO poll_options (id, poll_id, text, position) VALUES
    ('d3a00000-0000-4000-8000-000000000032', demo_poll, 'Суббота, 10:00', 0),
    ('d3a00000-0000-4000-8000-000000000033', demo_poll, 'Суббота, 16:00', 1),
    ('d3a00000-0000-4000-8000-000000000034', demo_poll, 'Воскресенье, 11:00', 2),
    ('d3a00000-0000-4000-8000-000000000038', 'd3a00000-0000-4000-8000-000000000037', 'У входа в дом 1', 0),
    ('d3a00000-0000-4000-8000-000000000039', 'd3a00000-0000-4000-8000-000000000037', 'Рядом с детской площадкой', 1)
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO fundraisers (id, post_id, target_amount, ends_at)
  VALUES ('d3a00000-0000-4000-8000-000000000040', md5('korshi-showcase/post/fundraiser')::uuid,
    120000, now() + interval '14 days')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO initiatives (id, post_id, stage, goal)
  VALUES ('d3a00000-0000-4000-8000-000000000035', md5('korshi-showcase/post/lights')::uuid,
    'discussion', 'Осветить пешеходную дорожку от площадки до первого подъезда')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO comments (id, post_id, author_id, content)
  VALUES ('d3a00000-0000-4000-8000-000000000036', md5('korshi-showcase/post/meeting')::uuid,
    demo_owner, 'Мы придём. Принесу фотографии двух вариантов велопарковки.')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO classifieds (id, author_id, complex_id, title, category, price, location, description) VALUES
    ('d3a00000-0000-4000-8000-000000000041', demo_owner, demo_complex, 'Детский самокат', 'Объявления', 6500, 'Дом 1', 'Складной самокат, подойдёт для прогулок во дворе.'),
    ('d3a00000-0000-4000-8000-000000000042', demo_resident, demo_complex, 'Уход за комнатными растениями', 'Услуги', 3000, 'Дом 1', 'Полью и проверю растения, пока вы в отъезде.'),
    ('d3a00000-0000-4000-8000-000000000043', demo_owner, demo_complex, 'Помощь с покраской скамеек', 'Подработки', 8000, 'Двор', 'Ищу помощника на два часа. Кисти и краска уже есть.'),
    ('d3a00000-0000-4000-8000-000000000044', demo_resident, demo_complex, 'Одолжите насос для велосипеда?', 'Помощь', NULL, 'Дом 1', 'Нужен ненадолго, верну в тот же вечер.')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO chat_members (chat_id, user_id)
  VALUES (demo_chat, demo_resident), (demo_chat, demo_owner), (demo_chat, demo_admin)
  ON CONFLICT (chat_id, user_id) DO NOTHING;

  INSERT INTO messages (id, chat_id, sender_id, content, created_at) VALUES
    ('d3a00000-0000-4000-8000-000000000051', demo_chat, demo_admin, 'Соседи, в субботу собираемся у площадки в 11:00.', now() - interval '3 hours'),
    ('d3a00000-0000-4000-8000-000000000052', demo_chat, demo_owner, 'Буду. Возьму план двора, чтобы отметить идеи.', now() - interval '2 hours'),
    ('d3a00000-0000-4000-8000-000000000053', demo_chat, demo_resident, 'Присоединюсь после прогулки с детьми.', now() - interval '1 hour')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO service_requests (id, created_by, complex_id, building_id, category, title, description, location,
    status, public_for_complex, assignee_id, assignee_name, sla_due_at, resolution_note, resolved_at)
  VALUES
    ('d3a00000-0000-4000-8000-000000000061', demo_resident, demo_complex, demo_building, 'repair',
      'Не горит свет у лифта', 'На первом этаже перегорела лампа рядом с лифтом.',
      'Дом 1, первый этаж', 'submitted', true, NULL, NULL, now() + interval '2 days', NULL, NULL),
    ('d3a00000-0000-4000-8000-000000000062', demo_owner, demo_complex, demo_building, 'cleaning',
      'Уборка после ремонта', 'После работ у входа остались пыль и упаковка.',
      'Дом 1, вход', 'in_progress', true, demo_admin, 'Демо-диспетчер', now() + interval '1 day', NULL, NULL),
    ('d3a00000-0000-4000-8000-000000000063', demo_resident, demo_complex, demo_building, 'territory',
      'Починить дверцу урны', 'Дверца урны у детской площадки не закрывалась.',
      'Двор, детская площадка', 'resolved', true, demo_admin, 'Демо-диспетчер', NULL, 'Крепление заменили.', now() - interval '1 day')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO finance_accounts (id, complex_id, name)
  VALUES (demo_finance, demo_complex, 'Учебный счёт ОСИ')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO finance_transactions (id, account_id, created_by, direction, category, title, amount, occurred_on) VALUES
    ('d3a00000-0000-4000-8000-000000000072', demo_finance, demo_admin, 'income', 'Взносы', 'Учебный пример поступления взносов', 180000, current_date - 12),
    ('d3a00000-0000-4000-8000-000000000073', demo_finance, demo_admin, 'expense', 'Уборка', 'Учебный пример оплаты уборки', 54000, current_date - 5),
    ('d3a00000-0000-4000-8000-000000000074', demo_finance, demo_admin, 'expense', 'Ремонт', 'Учебный пример замены светильников', 12600, current_date - 2)
  ON CONFLICT (id) DO NOTHING;

  UPDATE finance_accounts
  SET balance = (SELECT sum(CASE WHEN direction = 'income' THEN amount ELSE -amount END)
                 FROM finance_transactions WHERE account_id = demo_finance)
  WHERE id = demo_finance;

  INSERT INTO finance_budget_items (id, complex_id, year, category, planned, actual) VALUES
    ('d3a00000-0000-4000-8000-000000000075', demo_complex, extract(year FROM current_date)::integer, 'Уборка', 96000, 54000),
    ('d3a00000-0000-4000-8000-000000000076', demo_complex, extract(year FROM current_date)::integer, 'Ремонт', 45000, 12600)
  ON CONFLICT (complex_id, year, category) DO NOTHING;

  INSERT INTO home_schedule_items (id, complex_id, created_by, kind, title, location, starts_at, ends_at) VALUES
    ('d3a00000-0000-4000-8000-000000000081', demo_complex, demo_admin, 'cleaning', 'Уборка лестничных клеток', 'Дом 1', now() + interval '1 day', now() + interval '1 day 2 hours'),
    ('d3a00000-0000-4000-8000-000000000082', demo_complex, demo_admin, 'event', 'Встреча жителей', 'Двор у детской площадки', now() + interval '3 days', now() + interval '3 days 1 hour')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO parking_spots (id, complex_id, label, zone, kind) VALUES
    ('d3a00000-0000-4000-8000-000000000091', demo_complex, 'Г-01', 'Въезд со двора', 'guest'),
    ('d3a00000-0000-4000-8000-000000000092', demo_complex, 'Г-02', 'Въезд со двора', 'guest')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO work_orders (id, complex_id, building_id, created_by, kind, title, description, location, starts_at)
  VALUES ('d3a00000-0000-4000-8000-000000000093', demo_complex, demo_building, demo_admin, 'inspection',
    'Проверка освещения в подъезде', 'Проверим лампы на первом этаже и на лестнице.', 'Дом 1', now() + interval '2 days')
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO notifications (id, user_id, type, title, body)
  SELECT md5('korshi-showcase/notification/' || recipient.id)::uuid, recipient.id, 'system',
    'Встреча жителей', 'В субботу обсуждаем благоустройство двора у детской площадки.'
  FROM (VALUES (demo_admin), (demo_owner), (demo_resident)) AS recipient(id)
  ON CONFLICT (id) DO NOTHING;
END
$showcase$;

-- test_data.sql
-- Insert sample data and perform updates/deletes to generate history

INSERT INTO public.items (name, description, price, metadata) VALUES
('Widget A', 'First widget', 9.99, '{"color":"red"}'),
('Widget B', 'Second widget', 19.95, '{"color":"blue"}');

-- Update an item
UPDATE public.items SET price = 11.49, updated_at = now() WHERE id = 1;

-- Delete an item
DELETE FROM public.items WHERE id = 2;

-- Check history
-- SELECT * FROM public.data_versions WHERE table_name='items' ORDER BY changed_at DESC;
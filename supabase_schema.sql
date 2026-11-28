-- =======================================================
-- 🗄️ GlowCare AI - Supabase PostgreSQL Schema Script

-- =======================================================

-- 1. Create Products Table
CREATE TABLE IF NOT EXISTS public.products (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    brand TEXT NOT NULL,
    price NUMERIC NOT NULL,
    rating NUMERIC DEFAULT 4.5,
    category TEXT NOT NULL,
    image TEXT NOT NULL,
    description TEXT,
    ingredients JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Create Orders Table
CREATE TABLE IF NOT EXISTS public.orders (
    id TEXT PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    phone TEXT NOT NULL,
    wilaya TEXT NOT NULL,
    address TEXT NOT NULL,
    subtotal NUMERIC NOT NULL,
    discount NUMERIC NOT NULL DEFAULT 0,
    delivery NUMERIC NOT NULL,
    total NUMERIC NOT NULL,
    items JSONB DEFAULT '[]'::jsonb,
    status TEXT NOT NULL DEFAULT 'Pending',
    payment_method TEXT NOT NULL DEFAULT 'cod',
    payment_status TEXT NOT NULL DEFAULT 'cod',
    payment_reference TEXT NOT NULL DEFAULT '',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3. Enable Row Level Security (RLS)
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

-- Make the migration safe to re-run on an existing project.
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS discount NUMERIC NOT NULL DEFAULT 0;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'Pending';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS payment_method TEXT NOT NULL DEFAULT 'cod';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS payment_status TEXT NOT NULL DEFAULT 'cod';
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS payment_reference TEXT NOT NULL DEFAULT '';

-- Products: everyone can read the catalog.
DROP POLICY IF EXISTS "Public read products" ON public.products;
CREATE POLICY "Public read products" ON public.products
    FOR SELECT USING (true);

-- Verified seller/admin accounts may manage the catalogue (add/edit/delete
-- products). Enforced server-side; the client-side check alone is not enough.
DROP POLICY IF EXISTS "Admins manage products" ON public.products;
DROP POLICY IF EXISTS "Sellers manage products" ON public.products;
CREATE POLICY "Sellers manage products" ON public.products
    FOR ALL TO authenticated
    USING (lower(coalesce(auth.jwt() ->> 'email', '')) IN
           ('admin@glowcare.dz', 'dev@glowcare.dz', 'admin@glowcare.com',
            'admin1@glowcare.dz', 'admin2@glowcare.dz'))
    WITH CHECK (lower(coalesce(auth.jwt() ->> 'email', '')) IN
           ('admin@glowcare.dz', 'dev@glowcare.dz', 'admin@glowcare.com',
            'admin1@glowcare.dz', 'admin2@glowcare.dz'));

-- Orders: authenticated users only, and only their own rows.
-- Guest orders remain local-only on the device (see CheckoutScreen).
DROP POLICY IF EXISTS "Public insert orders" ON public.orders;
DROP POLICY IF EXISTS "Users read own orders" ON public.orders;
DROP POLICY IF EXISTS "Users insert own orders" ON public.orders;
DROP POLICY IF EXISTS "Users update own orders" ON public.orders;
DROP POLICY IF EXISTS "Users delete own orders" ON public.orders;

CREATE POLICY "Users insert own orders" ON public.orders
    FOR INSERT TO authenticated
    WITH CHECK (auth.uid() IS NOT NULL AND auth.uid() = user_id);

CREATE POLICY "Users read own orders" ON public.orders
    FOR SELECT TO authenticated
    USING (auth.uid() IS NOT NULL AND user_id = auth.uid());

CREATE POLICY "Users update own orders" ON public.orders
    FOR UPDATE TO authenticated
    USING (auth.uid() IS NOT NULL AND user_id = auth.uid())
    WITH CHECK (auth.uid() IS NOT NULL AND user_id = auth.uid());

CREATE POLICY "Users delete own orders" ON public.orders
    FOR DELETE TO authenticated
    USING (auth.uid() IS NOT NULL AND user_id = auth.uid());

-- Administrators may manage every order (seller dashboard).
DROP POLICY IF EXISTS "Admins manage all orders" ON public.orders;
CREATE POLICY "Admins manage all orders" ON public.orders
    FOR ALL TO authenticated
    USING (lower(coalesce(auth.jwt() ->> 'email', '')) IN
           ('admin@glowcare.dz', 'dev@glowcare.dz', 'admin@glowcare.com',
            'admin1@glowcare.dz', 'admin2@glowcare.dz'))
    WITH CHECK (lower(coalesce(auth.jwt() ->> 'email', '')) IN
           ('admin@glowcare.dz', 'dev@glowcare.dz', 'admin@glowcare.com',
            'admin1@glowcare.dz', 'admin2@glowcare.dz'));

-- 4. Sample Seed Data for Products (Optional)
INSERT INTO public.products (id, name, brand, price, rating, category, image, description, ingredients)
VALUES
('1', 'Niacinamide 10% + Zinc 1%', 'The Ordinary', 2400, 4.8, 'Skincare', 'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?w=500', 'High-strength vitamin and mineral blemish formula.', '["Niacinamide", "Zinc PCA", "Aqua"]'),
('2', 'Hydrating Facial Cleanser', 'CeraVe', 3600, 4.7, 'Skincare', 'https://images.unsplash.com/photo-1556228720-195a672e8a03?w=500', 'Cleanses and hydrates without disrupting the protective skin barrier.', '["Ceramides", "Hyaluronic Acid"]'),
('3', 'Lash Sensational Mascara', 'Maybelline', 2200, 4.6, 'Makeup', 'https://images.unsplash.com/photo-1631729371254-42c2892f0e6e?w=500', 'Volumizing mascara for full fan effect.', '["Aqua", "Beeswax", "Paraffin"]'),
('4', 'Eau de Parfum Rose Elegance', 'Maison Glow', 5800, 4.9, 'Fragrance', 'https://images.unsplash.com/photo-1592945403244-b3fbafd7f539?w=500', 'Luxurious rose fragrance with floral and warm notes.', '["Alcohol", "Parfum", "Rose Extract"]')
ON CONFLICT (id) DO NOTHING;

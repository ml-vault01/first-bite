import Foundation

enum RecipeData {
    static let builtInCuisines: [Cuisine] = [
        Cuisine(id: "mexican", name: "Mexican", country: "Mexico", region: .latinAmerican, flag: "🇲🇽", tint: 0xF6D36B, latitude: 23.6, longitude: -102.5,
                blurb: "Corn, chiles, beans and lime are the base of Mexican cooking, a tradition that goes back thousands of years."),
        Cuisine(id: "colombian", name: "Colombian", country: "Colombia", region: .latinAmerican, flag: "🇨🇴", tint: 0xF3B97A, latitude: 4.6, longitude: -74.1,
                blurb: "Colombian food is hearty and simple: arepas, rice, beans, plantains and slow-cooked stews."),
        Cuisine(id: "peruvian", name: "Peruvian", country: "Peru", region: .latinAmerican, flag: "🇵🇪", tint: 0xF2A99A, latitude: -9.2, longitude: -75.0,
                blurb: "Peru mixes Indigenous, Spanish, Chinese and Japanese cooking, with thousands of kinds of potatoes."),
        Cuisine(id: "brazilian", name: "Brazilian", country: "Brazil", region: .latinAmerican, flag: "🇧🇷", tint: 0xB9DDA0, latitude: -14.2, longitude: -51.9,
                blurb: "Brazil's food blends Indigenous, African and Portuguese roots: cassava, black beans and grilled meats."),
        Cuisine(id: "chinese", name: "Chinese", country: "China", region: .asian, flag: "🇨🇳", tint: 0xF2A3A3, latitude: 35.9, longitude: 104.2,
                blurb: "China has many regional styles, from mild Cantonese stir-fries to spicy Sichuan dishes."),
        Cuisine(id: "japanese", name: "Japanese", country: "Japan", region: .asian, flag: "🇯🇵", tint: 0xF1C6CF, latitude: 36.2, longitude: 138.3,
                blurb: "Japanese cooking values seasonal ingredients, rice, and umami from miso, soy and dashi."),
        Cuisine(id: "indian", name: "Indian", country: "India", region: .asian, flag: "🇮🇳", tint: 0xF7C07A, latitude: 20.6, longitude: 78.9,
                blurb: "Indian food layers whole and ground spices; many dishes are vegetarian and built on lentils and chickpeas."),
        Cuisine(id: "thai", name: "Thai", country: "Thailand", region: .asian, flag: "🇹🇭", tint: 0xC6E2B4, latitude: 15.9, longitude: 100.9,
                blurb: "Thai dishes balance sweet, sour, salty and spicy in every bite."),
        Cuisine(id: "vietnamese", name: "Vietnamese", country: "Vietnam", region: .asian, flag: "🇻🇳", tint: 0xBFE0D6, latitude: 14.1, longitude: 108.3,
                blurb: "Vietnamese food is fresh and bright: herbs, lime, rice noodles and clear, fragrant broths."),
        Cuisine(id: "italian", name: "Italian", country: "Italy", region: .european, flag: "🇮🇹", tint: 0xF5B8A0, latitude: 41.9, longitude: 12.6,
                blurb: "Italian cooking uses a few good ingredients: olive oil, tomatoes, garlic, cheese and pasta."),
        Cuisine(id: "french", name: "French", country: "France", region: .european, flag: "🇫🇷", tint: 0xC8D3F0, latitude: 46.2, longitude: 2.2,
                blurb: "French cooking shaped how restaurants around the world cook, but home food there is simple and comforting."),
        Cuisine(id: "polish", name: "Polish", country: "Poland", region: .european, flag: "🇵🇱", tint: 0xE9D3B0, latitude: 51.9, longitude: 19.1,
                blurb: "Polish food is warming: potatoes, cabbage, dumplings, mushrooms and sour cream."),
        Cuisine(id: "greek", name: "Greek", country: "Greece", region: .european, flag: "🇬🇷", tint: 0xB9D5EE, latitude: 39.1, longitude: 21.8,
                blurb: "Greek cooking is Mediterranean: olive oil, lemon, oregano, feta and fresh vegetables."),
        Cuisine(id: "moroccan", name: "Moroccan", country: "Morocco", region: .african, flag: "🇲🇦", tint: 0xF0B48C, latitude: 31.8, longitude: -7.1,
                blurb: "Moroccan dishes are slow-cooked with warm spices like cumin, cinnamon and ginger."),
        Cuisine(id: "egyptian", name: "Egyptian", country: "Egypt", region: .african, flag: "🇪🇬", tint: 0xEAD39C, latitude: 26.8, longitude: 30.8,
                blurb: "Egyptian food leans on beans, lentils, bread and rice, and is often vegetarian and very affordable."),
        Cuisine(id: "ethiopian", name: "Ethiopian", country: "Ethiopia", region: .african, flag: "🇪🇹", tint: 0xE7B79A, latitude: 9.1, longitude: 40.5,
                blurb: "Ethiopian stews, called wots, are eaten with injera, a spongy flatbread used instead of a fork."),
        Cuisine(id: "nigerian", name: "Nigerian", country: "Nigeria", region: .african, flag: "🇳🇬", tint: 0xBFDDB0, latitude: 9.1, longitude: 8.7,
                blurb: "Nigerian food is bold and spicy, with tomato-pepper bases, rice, yams and plantains."),
    ]

    /// Built-in cuisines plus any countries added by community recipes.
    static var cuisines: [Cuisine] { builtInCuisines + CommunityStore.shared.cuisines }

    /// Community recipes first, then the built-in ones.
    static var recipes: [Recipe] { CommunityStore.shared.recipes + builtInRecipes }

    static func cuisine(_ id: String) -> Cuisine {
        cuisines.first { $0.id == id } ?? builtInCuisines[0]
    }

    static func recipes(in cuisine: Cuisine) -> [Recipe] {
        recipes.filter { $0.cuisineID == cuisine.id }
    }

    static func recipe(_ id: String) -> Recipe? {
        recipes.first { $0.id == id }
    }

    /// Dishes to try next: same category or same everyday type, from a different cuisine first.
    static func related(to recipe: Recipe) -> [Recipe] {
        recipes
            .filter { $0.id != recipe.id }
            .map { other -> (Recipe, Int) in
                var score = Set(other.categories).intersection(recipe.categories).count * 2
                if other.everyday != nil && other.everyday == recipe.everyday { score += 3 }
                if other.cuisineID != recipe.cuisineID { score += 1 }
                return (other, score)
            }
            .filter { $0.1 > 1 }
            .sorted { $0.1 > $1.1 }
            .prefix(6)
            .map(\.0)
    }

    static let builtInRecipes: [Recipe] = [
        // MARK: Mexican
        Recipe(id: "tacos", name: "Carne Asada Tacos", cuisineID: "mexican", emoji: "🌮", minutes: 35, difficulty: .beginner, cost: 2, servings: 4,
               categories: [.beef], everyday: .handheld, isVegetarian: false,
               summary: "Spiced, seared steak in warm corn tortillas with onion, cilantro and lime.",
               culture: "Carne asada means \"grilled meat.\" In northern Mexico it is the center of weekend family cookouts.",
               ingredients: ["1 lb skirt steak", "8 small corn tortillas", "1 white onion, diced", "1 bunch cilantro, chopped", "2 limes, cut into wedges", "1 tbsp chili powder", "1 tsp cumin", "1 tsp salt", "2 tbsp olive oil", "Salsa, to serve"],
               steps: ["Mix the chili powder, cumin and salt, then rub the spice mix and olive oil over the steak.", "Let it rest for 15 minutes.", "Heat a skillet over high heat. Sear the steak 3–4 minutes per side, then let it rest 5 minutes.", "Slice the steak thinly against the grain and chop into bite-size pieces.", "Warm the tortillas in a dry pan for 30 seconds per side.", "Fill each tortilla with steak, onion and cilantro. Finish with a squeeze of lime and a spoonful of salsa."]),
        Recipe(id: "burritos", name: "Bean and Rice Burritos", cuisineID: "mexican", emoji: "🌯", minutes: 25, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: .handheld, isVegetarian: true,
               summary: "Cheap, filling burritos with seasoned beans, rice and cheese.",
               culture: "Large flour-tortilla burritos come from northern Mexico and the US border, where wheat grows better than corn.",
               ingredients: ["4 large flour tortillas", "1 can (15 oz) black beans, drained", "2 cups cooked rice", "1 cup shredded cheese", "1 tsp cumin", "1/2 tsp garlic powder", "Salsa and sour cream, to serve"],
               steps: ["Warm the beans in a pan with the cumin, garlic powder and a splash of water. Mash some of them with a fork.", "Warm the tortillas in a dry pan or microwave so they bend without tearing.", "Spread rice, beans and cheese down the middle of each tortilla.", "Fold in the sides, then roll it up tightly from the bottom.", "Toast seam-side down in a pan for 1–2 minutes per side. Serve with salsa and sour cream."]),
        Recipe(id: "guacamole", name: "Guacamole", cuisineID: "mexican", emoji: "🥑", minutes: 10, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie], everyday: .sides, isVegetarian: true,
               summary: "Fresh, chunky avocado dip with lime, onion and cilantro.",
               culture: "The Aztecs made a version called āhuacamōlli, which means \"avocado sauce.\"",
               ingredients: ["3 ripe avocados", "1 lime, juiced", "1/4 white onion, finely diced", "2 tbsp chopped cilantro", "1 small jalapeño, seeded and diced (optional)", "1/2 tsp salt", "Corn tortilla chips, to serve"],
               steps: ["Cut the avocados in half, remove the pits and scoop them into a bowl.", "Mash with a fork, leaving some chunks.", "Stir in the lime juice, onion, cilantro, jalapeño and salt.", "Taste and add more salt or lime if needed. Serve right away with chips."]),
        Recipe(id: "quesadillas", name: "Cheese Quesadillas", cuisineID: "mexican", emoji: "🧀", minutes: 15, difficulty: .beginner, cost: 1, servings: 2,
               categories: [.veggie, .comfort], everyday: .handheld, isVegetarian: true,
               summary: "Crispy tortillas folded around melted cheese. A perfect first recipe.",
               culture: "In Mexico City, quesadillas are a classic street-stall snack, often filled with mushrooms or squash blossoms.",
               ingredients: ["4 flour or corn tortillas", "1 1/2 cups shredded Oaxaca or Monterey Jack cheese", "1 tsp butter or oil", "Salsa, to serve"],
               steps: ["Heat a pan over medium heat and add a little butter.", "Place a tortilla in the pan and sprinkle cheese over half of it.", "Fold it in half and cook 2 minutes per side until golden and melted.", "Cut into wedges and serve with salsa."]),
        Recipe(id: "enchiladas", name: "Chicken Enchiladas", cuisineID: "mexican", emoji: "🫔", minutes: 45, difficulty: .intermediate, cost: 2, servings: 4,
               categories: [.chicken, .comfort], everyday: nil, isVegetarian: false,
               summary: "Rolled tortillas filled with chicken, covered in red sauce and baked with cheese.",
               culture: "Enchilada means \"seasoned with chile.\" Every region of Mexico has its own sauce.",
               ingredients: ["2 cups cooked, shredded chicken", "8 corn tortillas", "2 cups red enchilada sauce", "1 1/2 cups shredded cheese", "1/2 onion, diced", "Sour cream and cilantro, to serve"],
               steps: ["Heat the oven to 375°F (190°C).", "Mix the chicken with the onion, half the cheese and 1/2 cup of sauce.", "Warm the tortillas so they bend, then fill and roll each one.", "Spread 1/2 cup sauce in a baking dish, add the rolls seam-side down, and pour the rest of the sauce on top.", "Top with the remaining cheese and bake 20 minutes until bubbling.", "Finish with sour cream and cilantro."]),

        // MARK: Colombian
        Recipe(id: "arepas", name: "Arepas con Queso", cuisineID: "colombian", emoji: "🫓", minutes: 30, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: .handheld, isVegetarian: true,
               summary: "Crisp-outside, soft-inside corn cakes stuffed with melty cheese.",
               culture: "Arepas are eaten every day in Colombia and Venezuela, for breakfast, lunch or a late snack.",
               ingredients: ["2 cups precooked white cornmeal (masarepa)", "2 1/2 cups warm water", "1 tsp salt", "1 cup shredded mozzarella", "1 tbsp butter"],
               steps: ["Mix the cornmeal, salt and warm water into a soft dough. Rest 5 minutes.", "Knead in half the cheese, then divide into 8 balls and flatten to about 1/2 inch thick.", "Cook in a buttered pan over medium heat, 5–6 minutes per side, until golden.", "Split each arepa open and stuff with the rest of the cheese."]),

        // MARK: Peruvian
        Recipe(id: "lomo-saltado", name: "Lomo Saltado", cuisineID: "peruvian", emoji: "🥩", minutes: 30, difficulty: .intermediate, cost: 2, servings: 4,
               categories: [.beef], everyday: .rice, isVegetarian: false,
               summary: "A beef, tomato and onion stir-fry served with fries and rice.",
               culture: "Lomo saltado comes from chifa, the cooking of Chinese immigrants in Peru. It uses a wok and soy sauce.",
               ingredients: ["1 lb sirloin, cut into strips", "1 red onion, cut into thick strips", "2 tomatoes, cut into wedges", "3 tbsp soy sauce", "1 tbsp red wine vinegar", "2 cloves garlic, minced", "2 tbsp oil", "Cooked fries and rice, to serve"],
               steps: ["Season the beef with salt and pepper.", "Heat the oil in a large pan over high heat and sear the beef in batches, 1–2 minutes. Set aside.", "Add the onion and garlic and cook 2 minutes.", "Add the tomatoes, soy sauce and vinegar, then return the beef and toss for 1 minute.", "Fold in the fries and serve with rice."]),

        // MARK: Brazilian
        Recipe(id: "pao-de-queijo", name: "Pão de Queijo", cuisineID: "brazilian", emoji: "🧀", minutes: 35, difficulty: .beginner, cost: 1, servings: 6,
               categories: [.veggie], everyday: .sides, isVegetarian: true,
               summary: "Chewy, cheesy bread rolls made with tapioca flour. Naturally gluten-free.",
               culture: "These cheese breads come from Minas Gerais, where enslaved cooks made them from leftover cassava starch.",
               ingredients: ["2 cups tapioca flour", "1 cup milk", "1/2 cup oil", "1 tsp salt", "2 eggs", "1 1/2 cups grated Parmesan"],
               steps: ["Heat the oven to 400°F (200°C).", "Bring the milk, oil and salt to a simmer, then pour over the tapioca flour and stir.", "When warm, not hot, mix in the eggs and then the cheese.", "Scoop small balls onto a lined tray.", "Bake 20–25 minutes until puffed and golden."]),

        // MARK: Chinese
        Recipe(id: "fried-rice", name: "Egg Fried Rice", cuisineID: "chinese", emoji: "🍚", minutes: 15, difficulty: .beginner, cost: 1, servings: 2,
               categories: [.veggie, .comfort], everyday: .rice, isVegetarian: true,
               summary: "Quick fried rice with egg, peas and green onion. Great for leftover rice.",
               culture: "Fried rice was invented to use up day-old rice. Cold rice fries better because it is drier.",
               ingredients: ["3 cups cooked rice, cold", "2 eggs, beaten", "1 cup frozen peas and carrots", "3 green onions, sliced", "2 tbsp soy sauce", "1 tsp sesame oil", "2 tbsp oil"],
               steps: ["Heat 1 tbsp oil in a pan over high heat. Scramble the eggs, then move them to a plate.", "Add the rest of the oil and the peas and carrots. Cook 2 minutes.", "Add the rice and break up the clumps. Fry 3–4 minutes.", "Stir in the soy sauce, sesame oil, eggs and green onions. Serve hot."]),
        Recipe(id: "mongolian-beef", name: "Mongolian Beef", cuisineID: "chinese", emoji: "🥡", minutes: 40, difficulty: .intermediate, cost: 2, servings: 4,
               categories: [.beef], everyday: .rice, isVegetarian: false,
               summary: "Crispy strips of beef in a sweet, garlicky soy glaze.",
               culture: "Despite the name, this dish was created in Taiwanese and Chinese-American restaurants, not Mongolia.",
               ingredients: ["1 lb flank steak, thinly sliced", "1/4 cup cornstarch", "1/2 cup soy sauce", "1/3 cup brown sugar", "3 cloves garlic, minced", "1 tsp grated ginger", "4 green onions, cut into pieces", "3 tbsp oil", "Cooked rice, to serve"],
               steps: ["Toss the beef in cornstarch.", "Fry in hot oil in batches until crisp, 2–3 minutes. Set aside.", "In the same pan, cook the garlic and ginger 30 seconds.", "Add the soy sauce, brown sugar and 1/4 cup water. Simmer until it thickens slightly.", "Add the beef and green onions and toss to coat. Serve over rice."]),

        // MARK: Japanese
        Recipe(id: "miso-soup", name: "Miso Soup", cuisineID: "japanese", emoji: "🍵", minutes: 15, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: .soup, isVegetarian: true,
               summary: "A light, savory soup with tofu, seaweed and green onion.",
               culture: "In Japan, miso soup is served with most home meals, including breakfast.",
               ingredients: ["4 cups water (or vegetarian dashi)", "3 tbsp miso paste (check the label if you need it gluten-free)", "1/2 block soft tofu, cubed", "1 tbsp dried wakame seaweed", "2 green onions, sliced"],
               steps: ["Soak the wakame in water for 5 minutes, then drain.", "Heat the water or dashi until just simmering.", "Mix the miso with a ladle of hot broth until smooth, then stir it into the pot.", "Add the tofu and wakame and heat 2 minutes. Do not let it boil.", "Top with green onion."]),
        Recipe(id: "salmon-teriyaki", name: "Salmon Teriyaki", cuisineID: "japanese", emoji: "🍣", minutes: 20, difficulty: .beginner, cost: 3, servings: 2,
               categories: [.seafood], everyday: .rice, isVegetarian: false,
               summary: "Pan-seared salmon in a glossy, sweet soy glaze.",
               culture: "Teri means \"shine\" and yaki means \"grill,\" describing the glossy glaze.",
               ingredients: ["2 salmon fillets", "3 tbsp soy sauce", "2 tbsp mirin", "1 tbsp sugar", "1 tbsp oil", "Cooked rice and sesame seeds, to serve"],
               steps: ["Mix the soy sauce, mirin and sugar.", "Heat the oil in a pan over medium-high heat. Cook the salmon skin-side down 4 minutes.", "Flip and cook 2 minutes more.", "Pour in the sauce and spoon it over the salmon as it bubbles and thickens, about 1 minute.", "Serve over rice with sesame seeds."]),

        // MARK: Indian
        Recipe(id: "chana-masala", name: "Chana Masala", cuisineID: "indian", emoji: "🍛", minutes: 35, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: .rice, isVegetarian: true,
               summary: "Chickpeas simmered in a spiced tomato and onion sauce.",
               culture: "Chana masala is a Punjabi favorite, often sold at street stalls with fried bread called bhature.",
               ingredients: ["2 cans (15 oz) chickpeas, drained", "1 onion, diced", "1 can (14 oz) crushed tomatoes", "3 cloves garlic, minced", "1 tbsp grated ginger", "2 tsp garam masala", "1 tsp cumin", "1 tsp ground coriander", "2 tbsp oil", "Cooked rice, to serve"],
               steps: ["Cook the onion in oil over medium heat until golden, about 8 minutes.", "Add the garlic, ginger and spices and stir 1 minute.", "Add the tomatoes and simmer 5 minutes.", "Add the chickpeas and 1/2 cup water. Simmer 15 minutes, mashing a few chickpeas to thicken.", "Season with salt and serve with rice or naan."]),

        // MARK: Thai
        Recipe(id: "pad-thai", name: "Shrimp Pad Thai", cuisineID: "thai", emoji: "🍤", minutes: 30, difficulty: .intermediate, cost: 2, servings: 2,
               categories: [.seafood], everyday: nil, isVegetarian: false,
               summary: "Stir-fried rice noodles with shrimp, egg, peanuts and lime.",
               culture: "Pad thai became popular in the 1930s and 40s, when Thailand promoted it as a national dish.",
               ingredients: ["6 oz flat rice noodles", "8 oz shrimp, peeled", "2 eggs", "3 tbsp fish sauce", "2 tbsp brown sugar", "1 tbsp tamarind paste or lime juice", "1 cup bean sprouts", "3 green onions, sliced", "1/4 cup crushed peanuts", "Lime wedges"],
               steps: ["Soak the noodles in hot water for 8 minutes, then drain.", "Mix the fish sauce, sugar and tamarind.", "Stir-fry the shrimp in oil until pink, then push aside and scramble the eggs.", "Add the noodles and sauce and toss 2 minutes.", "Add the sprouts and green onions. Serve with peanuts and lime."]),

        // MARK: Vietnamese
        Recipe(id: "pho", name: "Quick Chicken Pho", cuisineID: "vietnamese", emoji: "🍜", minutes: 45, difficulty: .beginner, cost: 2, servings: 4,
               categories: [.chicken, .comfort], everyday: .soup, isVegetarian: false,
               summary: "A fragrant ginger and star anise broth with rice noodles and chicken.",
               culture: "Pho comes from northern Vietnam in the early 1900s and is often eaten for breakfast.",
               ingredients: ["8 cups chicken broth", "1 lb chicken breast", "1 onion, halved", "3-inch piece ginger, halved", "3 star anise", "1 cinnamon stick", "2 tbsp fish sauce", "8 oz rice noodles", "Basil, cilantro, lime, bean sprouts and sliced chile"],
               steps: ["Char the onion and ginger in a dry pan until blackened in spots.", "Simmer them in the broth with the star anise and cinnamon for 20 minutes.", "Add the chicken and poach 15 minutes, then shred it.", "Strain the broth and stir in the fish sauce.", "Cook the noodles, divide into bowls, top with chicken and pour over the hot broth.", "Add herbs, lime, sprouts and chile at the table."]),

        // MARK: Italian
        Recipe(id: "aglio-olio", name: "Spaghetti Aglio e Olio", cuisineID: "italian", emoji: "🧄", minutes: 15, difficulty: .beginner, cost: 1, servings: 2,
               categories: [.veggie, .comfort], everyday: .pasta, isVegetarian: true,
               summary: "Pasta with garlic, olive oil, chili flakes and parsley. Five ingredients.",
               culture: "A late-night favorite in Naples, made from pantry staples when the fridge is empty.",
               ingredients: ["8 oz spaghetti", "1/3 cup olive oil", "5 cloves garlic, thinly sliced", "1/2 tsp red chili flakes", "2 tbsp chopped parsley"],
               steps: ["Cook the spaghetti in salted water. Save 1 cup of pasta water before draining.", "Meanwhile, warm the oil and garlic over low heat until the garlic is pale golden.", "Add the chili flakes.", "Toss the pasta in the pan with a splash of pasta water until glossy.", "Stir in the parsley and serve. Add grated Parmesan on top if you like."]),
        Recipe(id: "lasagna", name: "Lasagna al Forno", cuisineID: "italian", emoji: "🍝", minutes: 120, difficulty: .intermediate, cost: 2, servings: 8,
               categories: [.beef, .comfort], everyday: .pasta, isVegetarian: false,
               summary: "Layers of pasta, meat sauce, ricotta and mozzarella baked until bubbling.",
               culture: "Baked lasagna is a Sunday and holiday dish in Italy, especially in Emilia-Romagna.",
               ingredients: ["12 lasagna noodles", "1 lb ground beef", "1 onion, diced", "3 cloves garlic", "1 jar (24 oz) marinara sauce", "15 oz ricotta", "1 egg", "3 cups shredded mozzarella", "1/2 cup Parmesan"],
               steps: ["Heat the oven to 375°F (190°C). Cook the noodles until just tender.", "Brown the beef with the onion and garlic, then stir in the marinara.", "Mix the ricotta, egg and half the Parmesan.", "Layer sauce, noodles, ricotta and mozzarella three times, ending with sauce and cheese.", "Cover with foil and bake 25 minutes, then uncover and bake 25 more.", "Rest 15 minutes before cutting."]),

        // MARK: French
        Recipe(id: "croque-monsieur", name: "Croque Monsieur", cuisineID: "french", emoji: "🥪", minutes: 20, difficulty: .beginner, cost: 2, servings: 2,
               categories: [.comfort], everyday: .handheld, isVegetarian: false,
               summary: "A toasted ham and cheese sandwich with creamy sauce on top.",
               culture: "First served in Paris cafés around 1910. Add a fried egg on top and it becomes a croque madame.",
               ingredients: ["4 slices bread", "4 slices ham", "1 cup grated Gruyère", "1 tbsp butter", "1 tbsp flour", "1/2 cup milk", "1 tsp Dijon mustard"],
               steps: ["Melt the butter, stir in the flour, then whisk in the milk until thick. Add a pinch of salt.", "Spread mustard on the bread, then add ham and half the cheese to make two sandwiches.", "Spread the sauce on top and sprinkle with the rest of the cheese.", "Broil 3–5 minutes until golden and bubbling."]),

        // MARK: Polish
        Recipe(id: "placki", name: "Potato Pancakes (Placki)", cuisineID: "polish", emoji: "🥔", minutes: 30, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: .sides, isVegetarian: true,
               summary: "Crispy grated potato pancakes, served with sour cream.",
               culture: "Placki ziemniaczane are a classic Polish home meal, sometimes topped with goulash.",
               ingredients: ["2 lb potatoes, peeled", "1 small onion", "1 egg", "3 tbsp flour", "1 tsp salt", "Oil for frying", "Sour cream, to serve"],
               steps: ["Grate the potatoes and onion, then squeeze out as much liquid as you can.", "Mix in the egg, flour and salt.", "Heat a thin layer of oil and drop in spoonfuls of the batter, flattening them.", "Fry 3–4 minutes per side until crisp. Serve with sour cream."]),

        // MARK: Greek
        Recipe(id: "greek-salad", name: "Greek Salad (Horiatiki)", cuisineID: "greek", emoji: "🥗", minutes: 10, difficulty: .beginner, cost: 2, servings: 4,
               categories: [.veggie], everyday: .sides, isVegetarian: true,
               summary: "Tomato, cucumber, onion, olives and a slab of feta. No lettuce.",
               culture: "Horiatiki means \"village salad.\" In Greece the feta is served as one block on top.",
               ingredients: ["4 tomatoes, cut into wedges", "1 cucumber, sliced", "1/2 red onion, thinly sliced", "1/2 cup Kalamata olives", "1 block feta", "1/4 cup olive oil", "1 tsp dried oregano"],
               steps: ["Put the tomatoes, cucumber, onion and olives in a bowl and season with salt.", "Place the feta on top.", "Drizzle with olive oil and sprinkle with oregano."]),

        // MARK: Moroccan
        Recipe(id: "tagine", name: "Chickpea and Vegetable Tagine", cuisineID: "moroccan", emoji: "🥘", minutes: 50, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: nil, isVegetarian: true,
               summary: "A warm, sweet-spiced stew of chickpeas, carrots and sweet potato.",
               culture: "A tagine is both the dish and the cone-shaped clay pot it is cooked in. A regular pot works too.",
               ingredients: ["1 can chickpeas, drained", "1 onion, diced", "2 carrots, chopped", "1 sweet potato, cubed", "1 can (14 oz) diced tomatoes", "1 tsp cumin", "1 tsp cinnamon", "1 tsp paprika", "1/4 cup dried apricots, chopped", "2 cups vegetable broth", "Couscous, to serve"],
               steps: ["Cook the onion in oil until soft.", "Add the spices and stir 1 minute.", "Add the carrots, sweet potato, tomatoes and broth. Simmer 20 minutes.", "Add the chickpeas and apricots and simmer 10 minutes more.", "Serve over couscous."]),

        // MARK: Egyptian
        Recipe(id: "ful-medames", name: "Ful Medames", cuisineID: "egyptian", emoji: "🫘", minutes: 15, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie], everyday: nil, isVegetarian: true,
               summary: "Warm mashed fava beans with garlic, lemon, cumin and olive oil.",
               culture: "Ful is Egypt's national breakfast and has been eaten there since the time of the pharaohs.",
               ingredients: ["2 cans fava beans", "2 cloves garlic, crushed", "1 lemon, juiced", "1 tsp cumin", "3 tbsp olive oil", "Chopped tomato and parsley", "Pita bread"],
               steps: ["Warm the beans with their liquid in a pot for 5 minutes.", "Mash about half the beans.", "Stir in the garlic, lemon juice, cumin and salt.", "Top with olive oil, tomato and parsley. Scoop up with pita."]),

        // MARK: Ethiopian
        Recipe(id: "misir-wot", name: "Misir Wot", cuisineID: "ethiopian", emoji: "🍲", minutes: 40, difficulty: .beginner, cost: 1, servings: 4,
               categories: [.veggie, .comfort], everyday: .soup, isVegetarian: true,
               summary: "Spicy red lentil stew flavored with berbere.",
               culture: "Misir wot is a staple on fasting days, when many Ethiopian Orthodox Christians eat no animal products.",
               ingredients: ["1 cup red lentils, rinsed", "2 onions, finely diced", "3 cloves garlic, minced", "1 tbsp grated ginger", "2 tbsp berbere spice", "2 tbsp tomato paste", "3 tbsp oil", "3 cups water"],
               steps: ["Cook the onions in a dry pot for 5 minutes, then add the oil and cook until soft.", "Add the garlic, ginger, berbere and tomato paste and stir 2 minutes.", "Add the lentils and water. Simmer 25 minutes, stirring often, until thick.", "Season with salt and serve with injera or rice."]),

        // MARK: Nigerian
        Recipe(id: "jollof", name: "Jollof Rice", cuisineID: "nigerian", emoji: "🍛", minutes: 60, difficulty: .intermediate, cost: 1, servings: 6,
               categories: [.comfort, .chicken], everyday: .rice, isVegetarian: false,
               summary: "Rice cooked in a smoky tomato and pepper sauce. Often served with chicken.",
               culture: "Nigeria and Ghana have a friendly, long-running rivalry over who makes the best jollof.",
               ingredients: ["2 cups long-grain rice, rinsed", "1 can (14 oz) tomatoes", "1 red bell pepper", "1 scotch bonnet (optional)", "1 onion", "3 tbsp tomato paste", "3 cups chicken broth", "1 tsp curry powder", "1 tsp thyme", "2 bay leaves", "1/4 cup oil"],
               steps: ["Blend the tomatoes, bell pepper, scotch bonnet and half the onion until smooth.", "Fry the rest of the onion in oil, add the tomato paste and fry 3 minutes.", "Add the blended sauce and cook 15 minutes until thick.", "Stir in the broth, spices and rice. Cover tightly and cook on low 30 minutes.", "Fluff and serve. A little crispy rice at the bottom is prized."]),
    ]
}

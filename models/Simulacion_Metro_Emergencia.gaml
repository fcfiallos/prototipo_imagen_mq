/**
* Name: SimulacionMetroEmergencia
* Based on the internal empty template. 
* Author: fcaro
* Tags: 
*/


model SimulacionMetroEmergencia


global {
	file mapa_imagen <- image_file("../includes/mapa_quito.png");
    // Definimos el tamaño del mundo como en el ejemplo TraficGroup
    geometry shape <- square(2000 #m);
    
    // Coordenadas fijas para las estaciones
    point pos_quitumbe <- {200, 1000};
    point pos_labrador <- {1800, 1000};

    init {
    	create mapa_de_fondo;
        // 1. Crear Estaciones
        create estacion {
            nombre <- "Quitumbe";
            location <- pos_quitumbe;
            color_estacion <- #red;
        }
        create estacion {
            nombre <- "Labrador";
            location <- pos_labrador;
            color_estacion <- #green;
        }

        // 2. Crear Trenes
        create tren number: 2 {
            location <- pos_quitumbe;
            // Inicialmente van al Labrador
            target <- pos_labrador;
        }
    }
    
    // Generador simple de pasajeros (como el traffic model)
    reflex crear_gente {
        if (flip(0.1)) { // 10% de probabilidad cada paso
            create pasajero {
                location <- pos_quitumbe;
                target <- pos_labrador;
                mi_estacion <- first(estacion where (each.location = pos_quitumbe));
                mi_estacion.pasajeros_esperando <- mi_estacion.pasajeros_esperando + self;
            }
        }
        if (flip(0.1)) {
            create pasajero {
                location <- pos_labrador;
                target <- pos_quitumbe;
                mi_estacion <- first(estacion where (each.location = pos_labrador));
                mi_estacion.pasajeros_esperando <- mi_estacion.pasajeros_esperando + self;
            }
        }
    }
}

// --- AGENTES ---

species estacion {
    string nombre;
    rgb color_estacion;
    list<pasajero> pasajeros_esperando;

    aspect default {
        draw circle(30) color: color_estacion border: #white;
        draw nombre color: #white at: location + {0, 40};
    }
}

species tren skills: [moving] {
    point target;
    rgb color_tren <- #blue;
    list<pasajero> pasajeros_a_bordo;
    int capacidad <- 50;
    int tiempo_espera <- 0;

    reflex mover when: tiempo_espera = 0 {
        // Usamos goto como en el ejemplo traffic
        do goto target: target speed: 20.0;

        // Si llegamos al destino
        if (location distance_to target < 5.0) {
            tiempo_espera <- 50; // Esperar 50 ciclos
        }
    }

    reflex operacion_estacion when: tiempo_espera > 0 {
        tiempo_espera <- tiempo_espera - 1;
        
        // Acciones cuando el tren está parado
        if (tiempo_espera = 40) { // Al principio de la parada
            // 1. Bajar gente
            ask pasajeros_a_bordo {
                do die; // Se van del sistema
            }
            pasajeros_a_bordo <- [];
            
            // 2. Subir gente
            estacion estacion_actual <- first(estacion at_distance 10.0);
            if (estacion_actual != nil) {
                int huecos <- capacidad - length(pasajeros_a_bordo);
                if (huecos > 0 and !empty(estacion_actual.pasajeros_esperando)) {
                    // Tomamos los pasajeros que caben (lógica manual segura)
                    int a_subir <- min([huecos, length(estacion_actual.pasajeros_esperando)]);
                    
                    // Bucle simple para subir pasajeros
                    loop i from: 0 to: a_subir - 1 {
                        pasajero p <- estacion_actual.pasajeros_esperando[0];
                        estacion_actual.pasajeros_esperando <- estacion_actual.pasajeros_esperando - p;
                        pasajeros_a_bordo <- pasajeros_a_bordo + p;
                        p.location <- location; // El pasajero se mueve al tren
                        p.estado <- "en_tren";
                        p.mi_tren <- self;
                    }
                }
            }
        }

        // Cuando termina la espera, cambiar destino
        if (tiempo_espera = 1) {
            if (target = pos_quitumbe) { target <- pos_labrador; }
            else { target <- pos_quitumbe; }
        }
    }

    aspect default {
        draw rectangle(40, 20) color: color_tren border: #white;
        draw "" + length(pasajeros_a_bordo) color: #white size: 10;
    }
}

species pasajero skills: [moving] {
    point target;
    string estado <- "esperando";
    estacion mi_estacion;
    tren mi_tren;

    reflex seguir_tren when: estado = "en_tren" {
        location <- mi_tren.location;
    }

    aspect default {
        if (estado = "esperando") {
            draw circle(5) color: #yellow;
        }
    }
    
}
//Agente es el fondo del mapa.
species mapa_de_fondo {
    aspect default {
        
        draw mapa_imagen anchor: #center size: world.shape.width;
    }
}

// --- EXPERIMENTO ---

experiment Metro_Demo type: gui {
    output {
        display "Mapa del Metro de Quito" {
            
            species mapa_de_fondo;
            species estacion;
            species tren;
            species pasajero;
        }
        
        // Gráfico simple
        display Graficos {
            chart "Ocupacion" type: series {
                data "Pasajeros esperando" value: sum(estacion collect length(each.pasajeros_esperando)) color: #yellow;
                data "Pasajeros viajando" value: sum(tren collect length(each.pasajeros_a_bordo)) color: #blue;
            }
        }
    }
}


#define IN1 18
#define IN2 19
#define IN3 21
#define IN4 22

int stepDelay = 8;

// Yarım adım dizisi (28BYJ-48 için en stabil)
int steps[8][4] = {
  {1, 0, 0, 0},
  {1, 1, 0, 0},
  {0, 1, 0, 0},
  {0, 1, 1, 0},
  {0, 0, 1, 0},
  {0, 0, 1, 1},
  {0, 0, 0, 1},
  {1, 0, 0, 1}
};

void setup() {
  pinMode(IN1, OUTPUT);
  pinMode(IN2, OUTPUT);
  pinMode(IN3, OUTPUT);
  pinMode(IN4, OUTPUT);
}

void setStep(int a, int b, int c, int d) {
  digitalWrite(IN1, a);
  digitalWrite(IN2, b);
  digitalWrite(IN3, c);
  digitalWrite(IN4, d);
}

void loop() {

  // İleri dön
  for (int i = 0; i < 2048; i++) {

    int s = i % 8;

    setStep(
      steps[s][0],
      steps[s][1],
      steps[s][2],
      steps[s][3]
    );

    delay(stepDelay);
  }

  delay(1000);

  // Geri dön
  for (int i = 2047; i >= 0; i--) {

    int s = i % 8;

    setStep(
      steps[s][0],
      steps[s][1],
      steps[s][2],
      steps[s][3]
    );

    delay(stepDelay);
  }

  delay(1000);
}